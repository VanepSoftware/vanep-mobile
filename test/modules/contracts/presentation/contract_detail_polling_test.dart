import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockFindContract findContract;
  late MockFindContractSummary findSummary;
  final pending = TestContract(
    token: 'c1',
    document: const TestContractDocumentInfo.pending(),
  );
  final ready = TestContract(
    token: 'c1',
    document: const TestContractDocumentInfo(),
  );
  final failed = TestContract(
    token: 'c1',
    document: const TestContractDocumentInfo.failed(),
  );

  setUp(() {
    findContract = MockFindContract();
    findSummary = MockFindContractSummary();
    when(() => findContract('c1')).thenAnswer((_) async => Ok(pending));
    when(() => findSummary('c1'))
        .thenAnswer((_) async => Ok(TestContractSummary()));
  });

  ContractDetailCubit build() => ContractDetailCubit(
    contractToken: 'c1',
    findContract: findContract,
    findContractSummary: findSummary,
    findSignatureLink: MockFindSignatureLink(),
  );

  // Answers each contract read in turn, repeating the last one.
  void answerInTurn(List<Result<ContractFailure, Contract>> answers) {
    var call = 0;
    when(() => findContract('c1')).thenAnswer((_) async {
      final answer = answers[call < answers.length ? call : answers.length - 1];
      call++;
      return answer;
    });
  }

  test('a pending document is read again after 1, 2, 3, 5, 8 and 13 s', () {
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      verify(() => findContract('c1')).called(1);

      for (final wait in [1, 2, 3, 5, 8, 13]) {
        async.elapse(Duration(seconds: wait) - const Duration(milliseconds: 1));
        verifyNever(() => findContract('c1'));
        async.elapse(const Duration(milliseconds: 1));
        verify(() => findContract('c1')).called(1);
      }

      expect(cubit.state.isDocumentSlow, isTrue);
      async.elapse(const Duration(minutes: 5));
      verifyNever(() => findContract('c1'));
      verify(() => findSummary('c1')).called(1);
      cubit.close();
    });
  });

  test('the reads stop once the document is ready', () {
    answerInTurn([Ok(pending), Ok(pending), Ok(ready)]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(seconds: 3));

      expect(cubit.state.contract, ready);
      expect(cubit.state.isDocumentSlow, isFalse);
      async.elapse(const Duration(minutes: 1));
      verify(() => findContract('c1')).called(3);
      cubit.close();
    });
  });

  test('the reads stop once the document failed', () {
    answerInTurn([Ok(pending), Ok(failed)]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(minutes: 1));

      expect(cubit.state.contract, failed);
      verify(() => findContract('c1')).called(2);
      cubit.close();
    });
  });

  test('a failed document is not read again by itself', () {
    when(() => findContract('c1')).thenAnswer((_) async => Ok(failed));
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(1);
      cubit.close();
    });
  });

  test('a network failure in between counts as one read', () {
    answerInTurn([
      Ok(pending),
      const Err(ContractFailure.network),
      Ok(pending),
      Ok(ready),
    ]);
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(seconds: 6));

      expect(cubit.state.contract, ready);
      verify(() => findContract('c1')).called(4);
      cubit.close();
    });
  });

  test('leaving the screen stops the reads', () {
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit.close();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(1);
    });
  });

  test('the background holds the reads, and coming back reads once', () {
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit.pause();
      async.elapse(const Duration(seconds: 20));
      verify(() => findContract('c1')).called(1);

      cubit.resume();
      async.flushMicrotasks();
      verify(() => findContract('c1')).called(1);

      async.elapse(const Duration(seconds: 1));
      verify(() => findContract('c1')).called(1);
      cubit.close();
    });
  });

  test('coming back with a ready document reads nothing', () {
    when(() => findContract('c1')).thenAnswer((_) async => Ok(ready));
    fakeAsync((async) {
      final cubit = build()..load();
      async.flushMicrotasks();
      cubit
        ..pause()
        ..resume();
      async.flushMicrotasks();

      verify(() => findContract('c1')).called(1);
      cubit.close();
    });
  });

  test('refreshing reads once without starting the reads over', () {
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(seconds: 32));
      expect(cubit.state.isDocumentSlow, isTrue);
      clearInteractions(findContract);
      clearInteractions(findSummary);

      cubit.refresh();
      async.flushMicrotasks();
      async.elapse(const Duration(minutes: 1));

      verify(() => findContract('c1')).called(1);
      expect(cubit.state.isDocumentSlow, isTrue);
      verifyNever(() => findSummary('c1'));
      cubit.close();
    });
  });

  test('refreshing into a ready document leaves the slow state', () {
    fakeAsync((async) {
      final cubit = build()..load();
      async.elapse(const Duration(seconds: 32));
      when(() => findContract('c1')).thenAnswer((_) async => Ok(ready));

      cubit.refresh();
      async.flushMicrotasks();

      expect(cubit.state.contract, ready);
      expect(cubit.state.isDocumentSlow, isFalse);
      cubit.close();
    });
  });
}
