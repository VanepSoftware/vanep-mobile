import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_state.dart';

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

  DriverContractsOverviewCubit build() => DriverContractsOverviewCubit(
    countMyContracts: countMyContracts,
    listMyContracts: listMyContracts,
  );

  const loading = DriverContractsOverviewState(
    status: DriverContractsOverviewStatus.loading,
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
    'loads the counts and a preview of 5 rows of each group',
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
      DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 2, active: 19, closed: 4),
        pending: itemsOf('p', 2),
        active: itemsOf('a', 5),
      ),
    ],
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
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
      DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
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

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
    'a driver without contracts gets the empty overview',
    setUp: () => answerCounts(
      const Ok(ContractListCounts(pending: 0, active: 0, closed: 0)),
    ),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      const DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
      ),
    ],
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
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
      const DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.loadFailed,
      ),
    ],
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
    'failed counts fail the load',
    setUp: () => answerCounts(const Err(ContractFailure.forbidden)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      loading,
      const DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.loadFailed,
      ),
    ],
  );

  final shown = DriverContractsOverviewState(
    status: DriverContractsOverviewStatus.ready,
    counts: const ContractListCounts(pending: 0, active: 1, closed: 0),
    active: itemsOf('a', 1),
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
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
      DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
        counts: const ContractListCounts(pending: 1, active: 0, closed: 1),
        pending: itemsOf('p', 1),
      ),
    ],
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
    'a failed reload keeps the overview and warns',
    setUp: () => answerCounts(const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) => cubit.load(),
    expect: () => [
      DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
        counts: shown.counts,
        active: shown.active,
        actionFailure: ContractFailure.network,
      ),
    ],
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
    'a reload that fails again warns again',
    setUp: () => answerCounts(const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) async {
      await cubit.load();
      await cubit.load();
    },
    expect: () {
      final warned = DriverContractsOverviewState(
        status: DriverContractsOverviewStatus.ready,
        counts: shown.counts,
        active: shown.active,
        actionFailure: ContractFailure.network,
      );
      return [warned, shown, warned];
    },
  );

  blocTest<DriverContractsOverviewCubit, DriverContractsOverviewState>(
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
