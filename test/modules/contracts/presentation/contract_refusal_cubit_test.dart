import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockRefuseContract refuse;
  final cancelled = TestContract(token: 'c1');

  setUpAll(() {
    registerFallbackValue(const ContractRefusal(ContractRefusalReason.other));
  });

  setUp(() => refuse = MockRefuseContract());

  ContractRefusalCubit build() =>
      ContractRefusalCubit(contractToken: 'c1', refuseContract: refuse);

  group('choosing', () {
    test('nothing chosen cannot be sent', () {
      expect(build().state.canSend, isFalse);
    });

    test('a reason can be sent', () {
      final cubit = build()
        ..chooseReason(ContractRefusalReason.foundAnotherTransport);

      expect(cubit.state.canSend, isTrue);
    });

    test('"Outro" needs a text that is not only spaces', () {
      final cubit = build()
        ..chooseReason(ContractRefusalReason.other)
        ..changeNote('   ');
      expect(cubit.state.canSend, isFalse);

      cubit.changeNote(' Mudamos de cidade ');
      expect(cubit.state.canSend, isTrue);
    });

    test('a new choice keeps the text written', () {
      final cubit = build()
        ..chooseReason(ContractRefusalReason.other)
        ..changeNote('Mudamos')
        ..chooseReason(ContractRefusalReason.noLongerNeeded);

      expect(cubit.state.note, 'Mudamos');
      expect(cubit.state.reason, ContractRefusalReason.noLongerNeeded);
    });
  });

  blocTest<ContractRefusalCubit, ContractRefusalState>(
    'sends the reason, spins and hands over the contract of the back',
    setUp: () =>
        when(() => refuse('c1', any())).thenAnswer((_) async => Ok(cancelled)),
    build: build,
    act: (cubit) async {
      cubit.chooseReason(ContractRefusalReason.foundAnotherTransport);
      await cubit.send();
    },
    skip: 1,
    expect: () => [
      const ContractRefusalState(
        status: ContractRefusalStatus.sending,
        reason: ContractRefusalReason.foundAnotherTransport,
      ),
      ContractRefusalState(
        status: ContractRefusalStatus.refused,
        reason: ContractRefusalReason.foundAnotherTransport,
        contract: cancelled,
      ),
    ],
    verify: (cubit) {
      verify(
        () => refuse(
          'c1',
          const ContractRefusal(ContractRefusalReason.foundAnotherTransport),
        ),
      ).called(1);
      expect(
        refusalOutcomeOf(cubit.state),
        ContractRefusalOutcome(
          ContractRefusalExit.refused,
          contract: cancelled,
        ),
      );
    },
  );

  test('"Outro" sends the text without the spaces around it', () async {
    when(() => refuse('c1', any())).thenAnswer((_) async => Ok(cancelled));
    final cubit = build()
      ..chooseReason(ContractRefusalReason.other)
      ..changeNote('  Mudamos de cidade  ');

    await cubit.send();

    verify(
      () => refuse(
        'c1',
        const ContractRefusal(
          ContractRefusalReason.other,
          note: 'Mudamos de cidade',
        ),
      ),
    ).called(1);
  });

  test('a text over the limit is not sent', () async {
    final cubit = build()
      ..chooseReason(ContractRefusalReason.other)
      ..changeNote('a' * (contractRefusalNoteMaxLength + 1));

    await cubit.send();

    expect(cubit.state.failure, ContractRefusalFailure.noteTooLong);
    verifyNever(() => refuse(any(), any()));
  });

  for (final failure in [
    ContractRefusalFailure.providerUnavailable,
    ContractRefusalFailure.network,
    ContractRefusalFailure.unexpected,
    ContractRefusalFailure.noteRequired,
    ContractRefusalFailure.noteTooLong,
  ]) {
    test('${failure.name} keeps the sheet with the choice', () async {
      when(() => refuse('c1', any())).thenAnswer((_) async => Err(failure));
      final cubit = build()
        ..chooseReason(ContractRefusalReason.other)
        ..changeNote('Mudamos');

      await cubit.send();

      expect(cubit.state.status, ContractRefusalStatus.failed);
      expect(cubit.state.failure, failure);
      expect(cubit.state.reason, ContractRefusalReason.other);
      expect(cubit.state.note, 'Mudamos');
      expect(cubit.state.canSend, isTrue);
      expect(refusalOutcomeOf(cubit.state), isNull);
    });
  }

  test(
    'reasonNotAllowed disables sending until another reason is chosen',
    () async {
      when(() => refuse('c1', any())).thenAnswer(
        (_) async => const Err(ContractRefusalFailure.reasonNotAllowed),
      );
      final cubit = build()
        ..chooseReason(ContractRefusalReason.foundAnotherTransport);

      await cubit.send();

      expect(cubit.state.status, ContractRefusalStatus.failed);
      expect(cubit.state.failure, ContractRefusalFailure.reasonNotAllowed);
      expect(cubit.state.canSend, isFalse);
      expect(refusalOutcomeOf(cubit.state), isNull);

      cubit.chooseReason(ContractRefusalReason.noLongerNeeded);

      expect(cubit.state.failure, isNull);
      expect(cubit.state.canSend, isTrue);
    },
  );

  for (final (failure, exit) in [
    (ContractRefusalFailure.alreadySigned, ContractRefusalExit.alreadySigned),
    (ContractRefusalFailure.notAwaiting, ContractRefusalExit.notAwaiting),
    (ContractRefusalFailure.disabled, ContractRefusalExit.disabled),
    (ContractRefusalFailure.notFound, ContractRefusalExit.unavailable),
    (ContractRefusalFailure.forbidden, ContractRefusalExit.unavailable),
  ]) {
    test('${failure.name} closes the sheet', () async {
      when(() => refuse('c1', any())).thenAnswer((_) async => Err(failure));
      final cubit = build()..chooseReason(ContractRefusalReason.noLongerNeeded);

      await cubit.send();

      expect(refusalOutcomeOf(cubit.state), ContractRefusalOutcome(exit));
    });
  }

  for (final (failure, kept) in [
    (ContractRefusalFailure.noteRequired, null),
    (
      ContractRefusalFailure.providerUnavailable,
      ContractRefusalFailure.providerUnavailable,
    ),
  ]) {
    test('editing the text after ${failure.name} leaves $kept', () async {
      when(() => refuse('c1', any())).thenAnswer((_) async => Err(failure));
      final cubit = build()
        ..chooseReason(ContractRefusalReason.other)
        ..changeNote('Mudamos');
      await cubit.send();

      cubit.changeNote('Mudamos de cidade');

      expect(cubit.state.failure, kept);
    });
  }

  test('nothing changes while sending', () async {
    when(() => refuse('c1', any())).thenAnswer((_) async => Ok(cancelled));
    final cubit = build()..chooseReason(ContractRefusalReason.noLongerNeeded);
    final sending = cubit.send();

    cubit.chooseReason(ContractRefusalReason.other);
    expect(cubit.state.reason, ContractRefusalReason.noLongerNeeded);
    await sending;
  });
}
