import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/signature_link_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

const second = Duration(seconds: 1);

// Short waits, so each reason is told apart by its count of reads.
const schedules = ContractPollingSchedules(
  document: [second],
  confirming: [second, second, second],
  preparing: [second, second],
  finishing: [second, second, second, second],
  deadlinePassed: [second, second, second],
);

void main() {
  late MockFindContract findContract;
  late MockFindContractSummary findSummary;
  late MockFindSignatureLink findLink;
  final now = DateTime.utc(2026, 12, 4, 12);
  final deadline = now.add(const Duration(hours: 47));

  TestContract contractWith(
    SignatureStatus? status, {
    ContractStatus contractStatus = ContractStatus.awaitingSignatures,
    SignatureSendFailureCode? sendFailureCode,
    DateTime? deadlineAt,
    DateTime? clientSignedAt,
  }) {
    return TestContract(
      token: 'c1',
      status: contractStatus,
      signature: TestContractSignature(
        status: status,
        sendFailureCode: sendFailureCode,
        deadlineAt: deadlineAt,
        clientSignedAt: clientSignedAt,
      ),
    );
  }

  final notSent = contractWith(SignatureStatus.notSent);
  final sendFailedInvalidEmail = contractWith(
    SignatureStatus.sendFailed,
    sendFailureCode: SignatureSendFailureCode.invalidSignerEmail,
  );
  final sendFailedGeneric = contractWith(SignatureStatus.sendFailed);
  final awaitingClient = contractWith(
    SignatureStatus.awaitingClient,
    deadlineAt: deadline,
  );
  final awaitingDriver = contractWith(
    SignatureStatus.awaitingDriver,
    deadlineAt: deadline,
    clientSignedAt: now,
  );
  final finishing = contractWith(SignatureStatus.finishing);

  setUp(() {
    findContract = MockFindContract();
    findSummary = MockFindContractSummary();
    findLink = MockFindSignatureLink();
    when(() => findSummary('c1'))
        .thenAnswer((_) async => Ok(TestContractSummary()));
    when(() => findLink('c1'))
        .thenAnswer((_) async => const Err(SignatureLinkFailure.notSent));
  });

  ContractDetailCubit build({
    DateTime? at,
    bool canRequestSignatureLink = true,
  }) => ContractDetailCubit(
    contractToken: 'c1',
    findContract: findContract,
    findContractSummary: findSummary,
    findSignatureLink: findLink,
    schedules: schedules,
    clock: () => at ?? now,
    canRequestSignatureLink: canRequestSignatureLink,
  );

  void answer(Contract contract) {
    when(() => findContract('c1')).thenAnswer((_) async => Ok(contract));
  }

  void answerInTurn(List<Result<ContractFailure, Contract>> answers) {
    var call = 0;
    when(() => findContract('c1')).thenAnswer((_) async {
      final next = answers[call < answers.length ? call : answers.length - 1];
      call++;
      return next;
    });
  }

  group('before the back sends the contract', () {
    test('not_sent is preparing, read twice and then slow', () {
      answer(notSent);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        expect(cubit.state.signingPhase, ContractSigningPhase.preparing);

        async.elapse(const Duration(seconds: 10));

        verify(() => findContract('c1')).called(3);
        verify(() => findLink('c1')).called(1);
        expect(cubit.state.signingPhase, ContractSigningPhase.preparingSlow);
        cubit.close();
      });
    });

    test('disabled is unavailable, with no reads', () {
      answer(notSent);
      when(() => findLink('c1'))
          .thenAnswer((_) async => const Err(SignatureLinkFailure.disabled));
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(const Duration(minutes: 1));

        expect(
          cubit.state.signingPhase,
          ContractSigningPhase.signingUnavailable,
        );
        verify(() => findContract('c1')).called(1);
        cubit.close();
      });
    });

    test('a network failure is preparing and asks for the link again', () {
      answer(notSent);
      var calls = 0;
      when(() => findLink('c1')).thenAnswer((_) async {
        calls++;
        return Err(
          calls == 1
              ? SignatureLinkFailure.network
              : SignatureLinkFailure.disabled,
        );
      });
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        expect(cubit.state.signingPhase, ContractSigningPhase.preparing);

        async.elapse(second);

        verify(() => findLink('c1')).called(2);
        expect(
          cubit.state.signingPhase,
          ContractSigningPhase.signingUnavailable,
        );
        cubit.close();
      });
    });

    for (final (name, result)
        in <(String, Result<SignatureLinkFailure, SignatureLink>)>[
          ('a link', Ok(SignatureLink(url: Uri.parse('https://x.example/a')))),
          ('send_failed', const Err(SignatureLinkFailure.sendFailed)),
          ('not_your_turn', const Err(SignatureLinkFailure.notYourTurn)),
          ('not_awaiting', const Err(SignatureLinkFailure.notAwaiting)),
          ('already_signed', const Err(SignatureLinkFailure.alreadySigned)),
          ('403', const Err(SignatureLinkFailure.forbidden)),
          ('404', const Err(SignatureLinkFailure.notFound)),
        ]) {
      test('$name means the contract changed, so it is read once more', () {
        answerInTurn([Ok(notSent), Ok(awaitingClient)]);
        when(() => findLink('c1')).thenAnswer((_) async => result);
        fakeAsync((async) {
          final cubit = build()..load();
          async.elapse(const Duration(minutes: 1));

          expect(cubit.state.contract, awaitingClient);
          expect(cubit.state.signingPhase, ContractSigningPhase.none);
          verify(() => findContract('c1')).called(2);
          verify(() => findLink('c1')).called(1);
          cubit.close();
        });
      });
    }

    test('the link is not asked for while the document is pending', () {
      answer(
        TestContract(
          token: 'c1',
          document: const TestContractDocumentInfo.pending(),
          signature: const TestContractSignature(
            status: SignatureStatus.notSent,
          ),
        ),
      );
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();

        verifyNever(() => findLink('c1'));
        cubit.close();
      });
    });

    test('preparing ends once the back sends the contract', () {
      answerInTurn([Ok(notSent), Ok(awaitingClient)]);
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(second);

        expect(cubit.state.contract, awaitingClient);
        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        async.elapse(const Duration(minutes: 1));
        verify(() => findContract('c1')).called(2);
        cubit.close();
      });
    });

    test('preparing polling stops when sending fails', () {
      answerInTurn([Ok(notSent), Ok(sendFailedInvalidEmail)]);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        expect(cubit.state.signingPhase, ContractSigningPhase.preparing);

        async.elapse(second);

        expect(cubit.state.contract, sendFailedInvalidEmail);
        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        async.elapse(const Duration(minutes: 2));
        verify(() => findContract('c1')).called(2);
        verify(() => findLink('c1')).called(1);
        cubit.close();
      });
    });

    test('send_failed on link probe reloads and stops polling', () {
      answerInTurn([Ok(notSent), Ok(sendFailedGeneric)]);
      when(() => findLink('c1'))
          .thenAnswer((_) async => const Err(SignatureLinkFailure.sendFailed));
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(const Duration(minutes: 1));

        expect(cubit.state.contract, sendFailedGeneric);
        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        verify(() => findContract('c1')).called(2);
        verify(() => findLink('c1')).called(1);
        cubit.close();
      });
    });

    test('loading send_failed neither asks for the link nor polls', () {
      answer(sendFailedInvalidEmail);
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(const Duration(minutes: 2));
        cubit
          ..pause()
          ..resume();
        async.elapse(const Duration(minutes: 1));

        expect(cubit.state.contract, sendFailedInvalidEmail);
        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        verify(() => findContract('c1')).called(1);
        verifyNever(() => findLink('c1'));
        cubit.close();
      });
    });

    test('never asks for the link as admin even when not sent', () {
      answer(notSent);
      fakeAsync((async) {
        final cubit = build(canRequestSignatureLink: false)..load();
        async.elapse(const Duration(minutes: 1));
        cubit.refresh();
        async.flushMicrotasks();

        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        verifyNever(() => findLink('c1'));
        cubit.close();
      });
    });

    test(
      'never asks for the link when a signed contract arrives as notSent',
      () {
        answer(
          contractWith(
            SignatureStatus.notSent,
            contractStatus: ContractStatus.signed,
          ),
        );
        fakeAsync((async) {
          final cubit = build()..load();
          async.elapse(const Duration(minutes: 2));
          cubit
            ..pause()
            ..resume();
          async.elapse(const Duration(minutes: 1));

          expect(cubit.state.signingPhase, ContractSigningPhase.none);
          verify(() => findContract('c1')).called(1);
          verifyNever(() => findLink('c1'));
          cubit.close();
        });
      },
    );

    test('never asks for the link when the contract has no signature', () {
      answer(TestContract(token: 'c1'));
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(const Duration(minutes: 1));

        verifyNever(() => findLink('c1'));
        cubit.close();
      });
    });
  });

  group('confirming', () {
    test('leaves on the first status that changes', () {
      answerInTurn([
        Ok(awaitingClient),
        Ok(awaitingClient),
        Ok(awaitingDriver),
      ]);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.startConfirming();
        expect(cubit.state.signingPhase, ContractSigningPhase.confirming);
        expect(cubit.state.hasTriedSigning, isTrue);

        async.elapse(const Duration(seconds: 2));

        expect(cubit.state.contract, awaitingDriver);
        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        expect(cubit.state.hasTriedSigning, isTrue);
        async.elapse(const Duration(minutes: 1));
        verify(() => findContract('c1')).called(3);
        cubit.close();
      });
    });

    test('is missing once its reads run out without a change', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.startConfirming();

        async.elapse(const Duration(minutes: 1));

        expect(cubit.state.signingPhase, ContractSigningPhase.confirmMissing);
        verify(() => findContract('c1')).called(4);
        cubit.close();
      });
    });

    test('opening the page again starts the reads over', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.startConfirming();
        async.elapse(const Duration(minutes: 1));
        clearInteractions(findContract);

        cubit.startConfirming();
        expect(cubit.state.signingPhase, ContractSigningPhase.confirming);
        async.elapse(const Duration(minutes: 1));

        verify(() => findContract('c1')).called(3);
        expect(cubit.state.signingPhase, ContractSigningPhase.confirmMissing);
        cubit.close();
      });
    });

    test('coming back from the background starts the reads over', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.startConfirming();
        async.elapse(const Duration(seconds: 2));
        cubit.pause();
        async.elapse(const Duration(minutes: 5));
        clearInteractions(findContract);

        cubit.resume();
        async.elapse(const Duration(minutes: 1));

        verify(() => findContract('c1')).called(4);
        expect(cubit.state.signingPhase, ContractSigningPhase.confirmMissing);
        cubit.close();
      });
    });
    test(
      'coming back from background in confirmMissing restarts confirming',
      () {
        answer(awaitingClient);
        fakeAsync((async) {
          final cubit = build()..load();
          async.flushMicrotasks();
          cubit.startConfirming();
          async.elapse(const Duration(minutes: 1));
          expect(cubit.state.signingPhase, ContractSigningPhase.confirmMissing);
          cubit.pause();
          clearInteractions(findContract);

          cubit.resume();
          expect(cubit.state.signingPhase, ContractSigningPhase.confirming);
          async.elapse(const Duration(minutes: 1));

          verify(() => findContract('c1')).called(4);
          expect(cubit.state.signingPhase, ContractSigningPhase.confirmMissing);
          cubit.close();
        });
      },
    );
  });

  test('finishing is read four times and enters finishingSlow', () {
    answer(finishing);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(5);
      expect(cubit.state.contract, finishing);
      expect(cubit.state.signingPhase, ContractSigningPhase.finishingSlow);

      final signed = contractWith(SignatureStatus.signed);
      answer(signed);
      cubit.refresh();
      async.flushMicrotasks();
      expect(cubit.state.signingPhase, ContractSigningPhase.none);
      cubit.close();
    });
  });

  for (final terminal in [SignatureStatus.signed, SignatureStatus.cancelled]) {
    test('finishing keeps polling until ${terminal.name} and stops', () {
      final resolved = contractWith(terminal);
      answerInTurn([Ok(finishing), Ok(finishing), Ok(resolved)]);
      fakeAsync((async) {
        final cubit = build()..load();
        async.elapse(const Duration(seconds: 2));

        expect(cubit.state.contract, resolved);
        async.elapse(const Duration(minutes: 2));
        verify(() => findContract('c1')).called(3);
        cubit.close();
      });
    });
  }

  test('the real waits of finishing read at 30 s, 1 min, 1 min 30 s and 2 min 30 s', () {
    answer(finishing);
    fakeAsync((async) {
      final cubit = ContractDetailCubit(
        contractToken: 'c1',
        findContract: findContract,
        findContractSummary: findSummary,
        findSignatureLink: findLink,
        clock: () => now,
      )..load();
      async.flushMicrotasks();
      clearInteractions(findContract);

      for (final wait in [30, 30, 30, 60]) {
        async.elapse(Duration(seconds: wait) - const Duration(milliseconds: 1));
        verifyNever(() => findContract('c1'));
        async.elapse(const Duration(milliseconds: 1));
        verify(() => findContract('c1')).called(1);
      }
      async.elapse(const Duration(minutes: 10));
      verifyNever(() => findContract('c1'));
      cubit.close();
    });
  });

  test('a passed deadline is read three times until the back cancels', () {
    answer(awaitingClient);
    fakeAsync((async) {
      final cubit = build(at: deadline)..load();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(4);
      cubit.close();
    });
  });

  test('the real waits of a passed deadline are 30, 30 and 60 s', () {
    expect(contractDeadlinePassedPollDelays, const [
      Duration(seconds: 30),
      Duration(seconds: 30),
      Duration(seconds: 60),
    ]);
  });

  test('a deadline still ahead is not read by itself', () {
    answer(awaitingClient);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(1);
      cubit.close();
    });
  });

  test('a new reason starts its own reads', () {
    answerInTurn([
      Ok(
        TestContract(
          token: 'c1',
          document: const TestContractDocumentInfo.pending(),
          signature: const TestContractSignature(
            status: SignatureStatus.notSent,
          ),
        ),
      ),
      Ok(notSent),
    ]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(second);
      expect(cubit.state.signingPhase, ContractSigningPhase.preparing);

      async.elapse(const Duration(seconds: 2));

      verify(() => findContract('c1')).called(4);
      expect(cubit.state.signingPhase, ContractSigningPhase.preparingSlow);
      cubit.close();
    });
  });

  test('refreshing with a contract that no longer opens is unavailable', () {
    answerInTurn([Ok(awaitingClient), const Err(ContractFailure.notFound)]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();

      cubit.refresh();
      async.flushMicrotasks();

      expect(cubit.state.status, ContractDetailStatus.unavailable);
      cubit.close();
    });
  });

  test('showing a contract changes it without a request', () {
    answer(awaitingClient);
    final cancelled = contractWith(SignatureStatus.cancelled);
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      clearInteractions(findContract);

      cubit.showContract(cancelled);
      async.elapse(const Duration(minutes: 1));

      expect(cubit.state.contract, cancelled);
      verifyNever(() => findContract('c1'));
      cubit.close();
    });
  });

  test('coming back reads a contract that awaits a signature', () {
    answer(awaitingClient);
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit
        ..pause()
        ..resume();
      async.flushMicrotasks();

      verify(() => findContract('c1')).called(2);
      cubit.close();
    });
  });

  test('the real waits of confirming', () {
    expect(contractConfirmingPollDelays, const [
      Duration(seconds: 2),
      Duration(seconds: 3),
      Duration(seconds: 5),
      Duration(seconds: 5),
      Duration(seconds: 10),
      Duration(seconds: 10),
      Duration(seconds: 15),
      Duration(seconds: 15),
      Duration(seconds: 15),
      Duration(seconds: 30),
      Duration(seconds: 30),
      Duration(seconds: 30),
      Duration(seconds: 45),
      Duration(seconds: 45),
      Duration(seconds: 60),
    ]);
  });

  group('after the screen closes', () {
    test('an answer of the link schedules nothing', () {
      answer(notSent);
      final link = Completer<Result<SignatureLinkFailure, SignatureLink>>();
      when(() => findLink('c1')).thenAnswer((_) => link.future);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.close();
        link.complete(const Err(SignatureLinkFailure.network));
        async.elapse(const Duration(minutes: 1));

        verify(() => findContract('c1')).called(1);
      });
    });

    test('the read after the link schedules nothing', () {
      final reload = Completer<Result<ContractFailure, Contract>>();
      var call = 0;
      when(() => findContract('c1')).thenAnswer((_) async {
        call++;
        return call == 1 ? Ok(notSent) : reload.future;
      });
      when(() => findLink('c1'))
          .thenAnswer((_) async => const Err(SignatureLinkFailure.notAwaiting));
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.close();
        reload.complete(Ok(notSent));
        async.elapse(const Duration(minutes: 1));

        expect(call, 2);
      });
    });

    test('confirming and showing a contract do nothing', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.close();

        expect(cubit.startConfirming, returnsNormally);
        expect(() => cubit.showContract(awaitingDriver), returnsNormally);
        async.flushMicrotasks();
      });
    });
  });

  test('the read after the link that no longer opens is unavailable', () {
    answerInTurn([Ok(notSent), const Err(ContractFailure.notFound)]);
    when(() => findLink('c1'))
        .thenAnswer((_) async => const Err(SignatureLinkFailure.notFound));
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();

      expect(cubit.state.status, ContractDetailStatus.unavailable);
      cubit.close();
    });
  });

  test('a late answer of the link does not undo a newer read', () {
    final link = Completer<Result<SignatureLinkFailure, SignatureLink>>();
    when(() => findLink('c1')).thenAnswer((_) => link.future);
    answerInTurn([Ok(notSent), Ok(awaitingClient)]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit.refresh();
      async.flushMicrotasks();
      link.complete(const Err(SignatureLinkFailure.notSent));
      async.flushMicrotasks();

      expect(cubit.state.contract, awaitingClient);
      expect(cubit.state.signingPhase, ContractSigningPhase.none);
      cubit.close();
    });
  });

  test('an older read that lands last is ignored', () {
    final older = Completer<Result<ContractFailure, Contract>>();
    var call = 0;
    when(() => findContract('c1')).thenAnswer((_) async {
      call++;
      return switch (call) {
        1 => Ok(awaitingClient),
        2 => older.future,
        _ => Ok(awaitingDriver),
      };
    });
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit
        ..refresh()
        ..refresh();
      async.flushMicrotasks();
      older.complete(Ok(awaitingClient));
      async.flushMicrotasks();

      expect(cubit.state.contract, awaitingDriver);
      cubit.close();
    });
  });

  group('what the signing tells the detail', () {
    test('not_sent on a contract not sent is preparing, read again', () {
      answer(notSent);
      when(() => findLink('c1'))
          .thenAnswer((_) async => const Err(SignatureLinkFailure.disabled));
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        expect(
          cubit.state.signingPhase,
          ContractSigningPhase.signingUnavailable,
        );

        cubit.learnFromSigning(ContractSigningIssue.notSent);

        expect(cubit.state.signingPhase, ContractSigningPhase.preparing);
        async.elapse(second);
        verify(() => findContract('c1')).called(2);
        cubit.close();
      });
    });

    test('not_sent on a contract already sent changes nothing', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();

        cubit.learnFromSigning(ContractSigningIssue.notSent);

        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        cubit.close();
      });
    });

    test(
      'disabled stops polling, and a manual refresh re-checks the link',
      () {
        answer(notSent);
        var linkCalls = 0;
        when(() => findLink('c1')).thenAnswer((_) async {
          linkCalls++;
          return Err(
            linkCalls == 1
                ? SignatureLinkFailure.disabled
                : SignatureLinkFailure.notSent,
          );
        });
        fakeAsync((async) {
          final cubit = build()..load();
          async.flushMicrotasks();
          expect(
            cubit.state.signingPhase,
            ContractSigningPhase.signingUnavailable,
          );

          async.elapse(const Duration(minutes: 1));
          verify(() => findLink('c1')).called(1);

          cubit.refresh();
          async.flushMicrotasks();

          verify(() => findLink('c1')).called(1);
          expect(cubit.state.signingPhase, ContractSigningPhase.preparing);
          expect(cubit.state.isRefreshing, isFalse);
          cubit.close();
        });
      },
    );

    test('refresh toggles isRefreshing while the read is in flight', () async {
      final pending = Completer<Result<ContractFailure, Contract>>();
      var calls = 0;
      when(() => findContract('c1')).thenAnswer((_) {
        calls++;
        return calls == 1
            ? Future.value(Ok(sendFailedGeneric))
            : pending.future;
      });
      final cubit = build();
      await cubit.load();
      expect(cubit.state.isRefreshing, isFalse);

      final refreshing = cubit.refresh();
      expect(cubit.state.isRefreshing, isTrue);

      pending.complete(Ok(sendFailedGeneric));
      await refreshing;
      expect(cubit.state.isRefreshing, isFalse);
      await cubit.close();
    });

    test('other issues change nothing', () {
      answer(awaitingClient);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();

        for (final issue in [
          ContractSigningIssue.noConnection,
          ContractSigningIssue.notOpened,
          ContractSigningIssue.unexpected,
        ]) {
          cubit.learnFromSigning(issue);
        }

        expect(cubit.state.signingPhase, ContractSigningPhase.none);
        cubit.close();
      });
    });

    test('a closed detail learns nothing', () {
      answer(notSent);
      fakeAsync((async) {
        final cubit = build()..load();
        async.flushMicrotasks();
        cubit.close();

        expect(
          () => cubit.learnFromSigning(ContractSigningIssue.disabled),
          returnsNormally,
        );
      });
    });
  });
}
