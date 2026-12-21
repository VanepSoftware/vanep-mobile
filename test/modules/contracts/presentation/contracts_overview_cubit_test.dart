import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

final pendingItems = [
  for (var i = 0; i < 2; i++) TestContractListItem(token: 'p$i'),
];
final activeItems = [
  for (var i = 0; i < 19; i++) TestContractListItem(token: 'a$i'),
];

List<ContractListItem> itemsOf(String prefix, int count) =>
    (prefix == 'p' ? pendingItems : activeItems).take(count).toList();

void main() {
  late MockCountMyContracts countMyContracts;
  late MockListMyContracts listMyContracts;

  setUpAll(() => registerFallbackValue(ContractListGroup.active));

  setUp(() {
    countMyContracts = MockCountMyContracts();
    listMyContracts = MockListMyContracts();
  });

  void answerCounts(Result<ContractFailure, ContractListCounts> result) {
    when(() => countMyContracts()).thenAnswer((_) async => result);
  }

  void answerGroup(
    ContractListGroup group,
    Result<ContractFailure, ContractListPage> result,
  ) {
    when(() => listMyContracts(group: group, page: 0))
        .thenAnswer((_) async => result);
  }

  Ok<ContractFailure, ContractListPage> pageOf(List<ContractListItem> items) {
    return Ok(
      ContractListPage(items: items, isLast: true, totalElements: items.length),
    );
  }

  ContractsOverviewCubit build() => ContractsOverviewCubit(
    countMyContracts: countMyContracts,
    listMyContracts: listMyContracts,
  );

  const loading = ContractsOverviewState(
    status: ContractsOverviewStatus.loading,
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'loads the counts, 5 pending rows and the first page in progress',
    setUp: () {
      answerCounts(
        const Ok(ContractListCounts(pending: 2, active: 19, closed: 4)),
      );
      answerGroup(ContractListGroup.pending, pageOf(itemsOf('p', 2)));
      answerGroup(ContractListGroup.active, pageOf(itemsOf('a', 19)));
    },
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 2, active: 19, closed: 4),
        pending: itemsOf('p', 2),
        active: itemsOf('a', 19),
      ),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'a first page that is not the last one says the group goes on',
    setUp: () {
      answerCounts(
        const Ok(ContractListCounts(pending: 0, active: 25, closed: 0)),
      );
      answerGroup(
        ContractListGroup.active,
        Ok(
          ContractListPage(
            items: itemsOf('a', 19),
            isLast: false,
            totalElements: 25,
          ),
        ),
      );
    },
    build: build,
    act: (cubit) => cubit.load(),
    skip: 1,
    expect: () => [
      ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 0, active: 25, closed: 0),
        active: itemsOf('a', 19),
        hasEveryActive: false,
      ),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'asks no rows of a group without contracts',
    setUp: () {
      answerCounts(
        const Ok(ContractListCounts(pending: 0, active: 3, closed: 0)),
      );
      answerGroup(ContractListGroup.active, pageOf(itemsOf('a', 3)));
    },
    build: build,
    act: (cubit) => cubit.load(),
    skip: 1,
    expect: () => [
      ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 0, active: 3, closed: 0),
        active: itemsOf('a', 3),
      ),
    ],
    verify: (_) => verifyNever(
      () => listMyContracts(
        group: ContractListGroup.pending,
        page: any(named: 'page'),
      ),
    ),
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'a driver without contracts gets the empty overview',
    setUp: () => answerCounts(
      const Ok(ContractListCounts(pending: 0, active: 0, closed: 0)),
    ),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      const ContractsOverviewState(status: ContractsOverviewStatus.ready),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'a failed group fails the load',
    setUp: () {
      answerCounts(
        const Ok(ContractListCounts(pending: 1, active: 1, closed: 0)),
      );
      answerGroup(ContractListGroup.pending, pageOf(itemsOf('p', 1)));
      answerGroup(ContractListGroup.active, const Err(ContractFailure.network));
    },
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      const ContractsOverviewState(status: ContractsOverviewStatus.loadFailed),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'failed counts fail the load',
    setUp: () => answerCounts(const Err(ContractFailure.forbidden)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      const ContractsOverviewState(status: ContractsOverviewStatus.loadFailed),
    ],
  );

  final shown = ContractsOverviewState(
    status: ContractsOverviewStatus.ready,
    counts: const ContractListCounts(pending: 0, active: 1, closed: 0),
    active: itemsOf('a', 1),
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'reloading keeps the overview on screen until the new one arrives',
    setUp: () {
      answerCounts(
        const Ok(ContractListCounts(pending: 1, active: 0, closed: 1)),
      );
      answerGroup(ContractListGroup.pending, pageOf(itemsOf('p', 1)));
    },
    build: build,
    seed: () => shown,
    act: (cubit) => cubit.load(),
    expect: () => [
      ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 1, active: 0, closed: 1),
        pending: itemsOf('p', 1),
      ),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'a failed reload keeps the overview and warns',
    setUp: () => answerCounts(const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) => cubit.load(),
    expect: () => [
      ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: shown.counts,
        active: shown.active,
        actionFailure: ContractFailure.network,
      ),
    ],
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'a reload that fails again warns again',
    setUp: () => answerCounts(const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) async {
      await cubit.load();
      await cubit.load();
    },
    expect: () {
      final warned = ContractsOverviewState(
        status: ContractsOverviewStatus.ready,
        counts: shown.counts,
        active: shown.active,
        actionFailure: ContractFailure.network,
      );
      return [warned, shown, warned];
    },
  );

  blocTest<ContractsOverviewCubit, ContractsOverviewState>(
    'loads only the first time the segment is chosen',
    setUp: () => answerCounts(
      const Ok(ContractListCounts(pending: 0, active: 0, closed: 0)),
    ),
    build: build,
    act: (cubit) async {
      await cubit.loadOnce();
      await cubit.loadOnce();
    },
    verify: (_) => verify(() => countMyContracts()).called(1),
  );
}
