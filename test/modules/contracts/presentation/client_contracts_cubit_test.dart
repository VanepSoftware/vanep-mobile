import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_state.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

typedef PageResult = Result<ContractFailure, ContractListPage>;

final pending1 = TestContractListItem(token: 'p1');
final pending2 = TestContractListItem(token: 'p2');
final active1 = TestContractListItem(token: 'a1');
final active2 = TestContractListItem(token: 'a2');

Ok<ContractFailure, ContractListPage> pageOf(
  List<ContractListItem> items, {
  bool isLast = true,
}) {
  return Ok(ContractListPage(items: items, isLast: isLast, totalElements: 0));
}

void main() {
  late MockCountMyContracts countMyContracts;
  late MockListMyContracts listMyContracts;

  setUpAll(() => registerFallbackValue(ContractListGroup.active));

  setUp(() {
    countMyContracts = MockCountMyContracts();
    listMyContracts = MockListMyContracts();
  });

  void answerCounts(int pending, int active, int closed) {
    when(() => countMyContracts()).thenAnswer(
      (_) async => Ok(
        ContractListCounts(pending: pending, active: active, closed: closed),
      ),
    );
  }

  void answer(ContractListGroup group, int page, PageResult result) {
    when(() => listMyContracts(group: group, page: page))
        .thenAnswer((_) async => result);
  }

  ClientContractsCubit build() => ClientContractsCubit(
    countMyContracts: countMyContracts,
    listMyContracts: listMyContracts,
  );

  test('reads the pending group to the end, then the active one', () async {
    answerCounts(3, 1, 0);
    answer(ContractListGroup.pending, 0, pageOf([pending1], isLast: false));
    answer(ContractListGroup.pending, 1, pageOf([pending2]));
    answer(ContractListGroup.active, 0, pageOf([active1]));
    final cubit = build();

    await cubit.load();
    expect(cubit.state.items, [pending1]);
    expect(cubit.state.nextGroup, ContractListGroup.pending);
    await cubit.loadMore();

    expect(cubit.state.items, [pending1, pending2, active1]);
    expect(cubit.state.nextGroup, isNull);
    expect(cubit.state.canLoadMore, isFalse);
    await cubit.close();
  });

  test('asks the active group right after the last pending page', () async {
    answerCounts(1, 2, 0);
    answer(ContractListGroup.pending, 0, pageOf([pending1]));
    answer(ContractListGroup.active, 0, pageOf([active1], isLast: false));
    answer(ContractListGroup.active, 1, pageOf([active2]));
    final cubit = build();

    await cubit.load();
    expect(cubit.state.items, [pending1, active1]);
    expect(cubit.state.nextGroup, ContractListGroup.active);
    expect(cubit.state.nextPage, 1);
    await cubit.loadMore();

    expect(cubit.state.items, [pending1, active1, active2]);
    await cubit.close();
  });

  blocTest<ClientContractsCubit, ClientContractsState>(
    'without pending it starts with the active group',
    setUp: () {
      answerCounts(0, 1, 2);
      answer(ContractListGroup.active, 0, pageOf([active1]));
    },
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ClientContractsState(),
      ClientContractsState(
        status: ClientContractsStatus.ready,
        counts: const ContractListCounts(pending: 0, active: 1, closed: 2),
        items: [active1],
      ),
    ],
    verify: (_) => verifyNever(
      () => listMyContracts(
        group: ContractListGroup.pending,
        page: any(named: 'page'),
      ),
    ),
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'only closed contracts asks no page',
    setUp: () => answerCounts(0, 0, 3),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ClientContractsState(),
      const ClientContractsState(
        status: ClientContractsStatus.ready,
        counts: ContractListCounts(pending: 0, active: 0, closed: 3),
      ),
    ],
    verify: (_) => verifyNever(
      () => listMyContracts(
        group: any(named: 'group'),
        page: any(named: 'page'),
      ),
    ),
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'failed counts show the error',
    setUp: () =>
        when(() => countMyContracts())
            .thenAnswer((_) async => const Err(ContractFailure.network)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ClientContractsState(),
      const ClientContractsState(status: ClientContractsStatus.loadFailed),
    ],
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'a failed first page shows the error',
    setUp: () {
      answerCounts(1, 0, 0);
      answer(ContractListGroup.pending, 0, const Err(ContractFailure.network));
    },
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ClientContractsState(),
      const ClientContractsState(status: ClientContractsStatus.loadFailed),
    ],
  );

  final shown = ClientContractsState(
    status: ClientContractsStatus.ready,
    counts: const ContractListCounts(pending: 1, active: 0, closed: 0),
    items: [pending1],
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'reloading starts again from the first pending, keeping the rows meanwhile',
    setUp: () {
      answerCounts(0, 1, 1);
      answer(ContractListGroup.active, 0, pageOf([active1]));
    },
    build: build,
    seed: () => shown,
    act: (cubit) => cubit.load(),
    expect: () => [
      ClientContractsState(
        status: ClientContractsStatus.ready,
        counts: const ContractListCounts(pending: 0, active: 1, closed: 1),
        items: [active1],
      ),
    ],
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'a failed reload keeps the rows and warns',
    setUp: () =>
        when(() => countMyContracts())
            .thenAnswer((_) async => const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) => cubit.load(),
    expect: () => [shown.copyWith(actionFailure: ContractFailure.network)],
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'a reload that fails again warns again',
    setUp: () =>
        when(() => countMyContracts())
            .thenAnswer((_) async => const Err(ContractFailure.network)),
    build: build,
    seed: () => shown,
    act: (cubit) async {
      await cubit.load();
      await cubit.load();
    },
    expect: () => [
      shown.copyWith(actionFailure: ContractFailure.network),
      shown,
      shown.copyWith(actionFailure: ContractFailure.network),
    ],
  );

  blocTest<ClientContractsCubit, ClientContractsState>(
    'a failed next page keeps the rows, warns and stops asking',
    setUp: () =>
        answer(ContractListGroup.active, 1, const Err(ContractFailure.network)),
    build: build,
    seed: () => ClientContractsState(
      status: ClientContractsStatus.ready,
      counts: const ContractListCounts(pending: 0, active: 40, closed: 0),
      items: [active1],
      nextGroup: ContractListGroup.active,
      nextPage: 1,
    ),
    act: (cubit) async {
      await cubit.loadMore();
      await cubit.loadMore();
    },
    skip: 1,
    expect: () => [
      ClientContractsState(
        status: ClientContractsStatus.ready,
        counts: const ContractListCounts(pending: 0, active: 40, closed: 0),
        items: [active1],
        nextGroup: ContractListGroup.active,
        nextPage: 1,
        loadMoreFailed: true,
        actionFailure: ContractFailure.network,
      ),
    ],
    verify: (_) =>
        verify(() => listMyContracts(group: ContractListGroup.active, page: 1))
            .called(1),
  );

  test('a reload after the screen closed does nothing', () async {
    final cubit = build();
    await cubit.close();

    await cubit.load();

    verifyNever(() => countMyContracts());
  });

  test('no next page is asked while the screen reloads', () async {
    final counts = Completer<Result<ContractFailure, ContractListCounts>>();
    when(() => countMyContracts()).thenAnswer((_) => counts.future);
    answer(ContractListGroup.active, 0, pageOf([active2]));
    final cubit = build()
      ..emit(
        ClientContractsState(
          status: ClientContractsStatus.ready,
          counts: const ContractListCounts(pending: 0, active: 40, closed: 0),
          items: [active1],
          nextGroup: ContractListGroup.active,
          nextPage: 1,
        ),
      );

    final reload = cubit.load();
    await cubit.loadMore();
    counts.complete(
      const Ok(ContractListCounts(pending: 0, active: 1, closed: 0)),
    );
    await reload;

    verifyNever(
      () => listMyContracts(group: ContractListGroup.active, page: 1),
    );
    expect(cubit.state.items, [active2]);
    await cubit.close();
  });
}
