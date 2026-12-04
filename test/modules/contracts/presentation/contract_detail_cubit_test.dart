import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockFindContract findContract;
  late MockFindContractSummary findSummary;
  final contract = TestContract(
    token: 'c1',
    document: const TestContractDocumentInfo(),
  );
  final contractWithoutDocument = TestContract(token: 'c1', document: null);
  final summary = TestContractSummary();

  setUp(() {
    findContract = MockFindContract();
    findSummary = MockFindContractSummary();
    when(() => findContract('c1')).thenAnswer((_) async => Ok(contract));
    when(() => findSummary('c1')).thenAnswer((_) async => Ok(summary));
  });

  ContractDetailCubit build() => ContractDetailCubit(
    contractToken: 'c1',
    findContract: findContract,
    findContractSummary: findSummary,
    findSignatureLink: MockFindSignatureLink(),
  );

  blocTest<ContractDetailCubit, ContractDetailState>(
    'loads the contract and its summary',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ContractDetailState(status: ContractDetailStatus.loading),
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
        summary: summary,
      ),
    ],
  );

  test(
    'asks for the summary only once the contract has its document',
    () async {
      final pendingContract = Completer<Result<ContractFailure, Contract>>();
      when(() => findContract('c1')).thenAnswer((_) => pendingContract.future);
      final cubit = build();
      addTearDown(cubit.close);

      final loading = cubit.load();
      await Future<void>.delayed(Duration.zero);

      verifyNever(() => findSummary(any()));
      pendingContract.complete(Ok(contract));
      await loading;
      verify(() => findSummary('c1')).called(1);
    },
  );

  blocTest<ContractDetailCubit, ContractDetailState>(
    'a contract without its document opens without the summary',
    setUp: () =>
        when(() => findContract('c1'))
            .thenAnswer((_) async => Ok(contractWithoutDocument)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ContractDetailState(status: ContractDetailStatus.loading),
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contractWithoutDocument,
      ),
    ],
    verify: (_) => verifyNever(() => findSummary(any())),
  );

  for (final failure in [ContractFailure.network, ContractFailure.unexpected]) {
    blocTest<ContractDetailCubit, ContractDetailState>(
      'a $failure of either request offers to try again',
      setUp: () =>
          when(() => findSummary('c1')).thenAnswer((_) async => Err(failure)),
      build: build,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        const ContractDetailState(status: ContractDetailStatus.failed),
      ],
    );
  }

  for (final failure in [ContractFailure.notFound, ContractFailure.forbidden]) {
    blocTest<ContractDetailCubit, ContractDetailState>(
      'a contract that is $failure leaves the screen',
      setUp: () =>
          when(() => findContract('c1')).thenAnswer((_) async => Err(failure)),
      build: build,
      act: (cubit) => cubit.load(),
      skip: 1,
      expect: () => [
        const ContractDetailState(status: ContractDetailStatus.unavailable),
      ],
    );
  }

  blocTest<ContractDetailCubit, ContractDetailState>(
    'trying again reads both again',
    build: build,
    seed: () => const ContractDetailState(status: ContractDetailStatus.failed),
    act: (cubit) => cubit.load(),
    skip: 1,
    expect: () => [
      ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: contract,
        summary: summary,
      ),
    ],
  );
}
