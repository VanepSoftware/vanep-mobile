import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockFindContract findContract;
  late MockFindContractSummary findSummary;
  final contract = TestContract(token: 'c1');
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

  test('asks for the contract and the summary at the same time', () async {
    final pendingContract = Completer<Result<ContractFailure, Contract>>();
    final pendingSummary =
        Completer<Result<ContractFailure, ContractSummary>>();
    when(() => findContract('c1')).thenAnswer((_) => pendingContract.future);
    when(() => findSummary('c1')).thenAnswer((_) => pendingSummary.future);
    final cubit = build();
    addTearDown(cubit.close);

    final loading = cubit.load();
    await Future<void>.delayed(Duration.zero);

    verify(() => findContract('c1')).called(1);
    verify(() => findSummary('c1')).called(1);
    pendingContract.complete(Ok(contract));
    pendingSummary.complete(Ok(summary));
    await loading;
  });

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
