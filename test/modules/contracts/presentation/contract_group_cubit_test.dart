import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_state.dart';

import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

typedef PageResult = Result<ContractFailure, ContractListPage>;

final first = TestContractListItem(token: 'c1');
final second = TestContractListItem(token: 'c2');
final third = TestContractListItem(token: 'c3');

ContractListPage pageOf(
  List<ContractListItem> items, {
  bool isLast = true,
  int? total,
}) {
  return ContractListPage(
    items: items,
    isLast: isLast,
    totalElements: total ?? items.length,
  );
}

void main() {
  late MockListMyContracts listMyContracts;

  setUpAll(() => registerFallbackValue(ContractListGroup.active));

  setUp(() => listMyContracts = MockListMyContracts());

  void answer(int page, PageResult result, {String? query}) {
    when(
      () => listMyContracts(
        group: ContractListGroup.active,
        page: page,
        query: query,
      ),
    ).thenAnswer((_) async => result);
  }

  ContractGroupCubit build() {
    return ContractGroupCubit(
      listMyContracts: listMyContracts,
      group: ContractListGroup.active,
      searchDelay: const Duration(milliseconds: 10),
    );
  }

  ContractGroupState readyWith(
    List<ContractListItem> items, {
    bool isLast = true,
    int? total,
    int nextPage = 1,
    String query = '',
  }) {
    return ContractGroupState(
      status: ContractGroupStatus.ready,
      items: items,
      isLast: isLast,
      totalElements: total ?? items.length,
      nextPage: nextPage,
      query: query,
    );
  }

  blocTest<ContractGroupCubit, ContractGroupState>(
    'loads the first page of the group',
    setUp: () => answer(0, Ok(pageOf([first], isLast: false, total: 19))),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ContractGroupState(),
      readyWith([first], isLast: false, total: 19),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'a failed first page shows the error',
    setUp: () => answer(0, const Err(ContractFailure.network)),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => [
      const ContractGroupState(),
      const ContractGroupState(status: ContractGroupStatus.loadFailed),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'loads the next page and appends it',
    setUp: () => answer(1, Ok(pageOf([second], total: 2))),
    build: build,
    seed: () => readyWith([first], isLast: false, total: 2),
    act: (cubit) => cubit.loadMore(),
    expect: () => [
      readyWith([first], isLast: false, total: 2).copyWith(isLoadingMore: true),
      readyWith([first, second], total: 2, nextPage: 2),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'asks no page past the last nor while one is on the way',
    build: build,
    seed: () => readyWith([first]),
    act: (cubit) async {
      await cubit.loadMore();
      cubit.emit(
        readyWith([first], isLast: false).copyWith(isLoadingMore: true),
      );
      await cubit.loadMore();
    },
    verify: (_) => verifyNever(
      () => listMyContracts(
        group: any(named: 'group'),
        page: any(named: 'page'),
        query: any(named: 'query'),
      ),
    ),
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'a failed next page keeps the rows and warns',
    setUp: () => answer(1, const Err(ContractFailure.network)),
    build: build,
    seed: () => readyWith([first], isLast: false),
    act: (cubit) => cubit.loadMore(),
    expect: () => [
      readyWith([first], isLast: false).copyWith(isLoadingMore: true),
      readyWith([
        first,
      ], isLast: false).copyWith(actionFailure: ContractFailure.network),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'refreshing keeps the rows on screen until the new page arrives',
    setUp: () => answer(0, Ok(pageOf([second]))),
    build: build,
    seed: () => readyWith([first]),
    act: (cubit) => cubit.load(),
    expect: () => [
      readyWith([second]),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'a failed refresh keeps the rows and warns',
    setUp: () => answer(0, const Err(ContractFailure.network)),
    build: build,
    seed: () => readyWith([first]),
    act: (cubit) => cubit.load(),
    expect: () => [
      readyWith([first]).copyWith(actionFailure: ContractFailure.network),
    ],
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'searches after the typing stops, from the first page',
    setUp: () => answer(0, Ok(pageOf([second])), query: 'joao'),
    build: build,
    seed: () => readyWith([first, third], nextPage: 2),
    act: (cubit) async {
      cubit
        ..search('jo')
        ..search(' joao ');
      await Future<void>.delayed(const Duration(milliseconds: 30));
    },
    expect: () => [
      const ContractGroupState(query: 'joao'),
      readyWith([second], query: 'joao'),
    ],
    verify: (_) => verifyNever(
      () => listMyContracts(
        group: ContractListGroup.active,
        page: 0,
        query: 'jo',
      ),
    ),
  );

  blocTest<ContractGroupCubit, ContractGroupState>(
    'clearing the search lists the group without a query',
    setUp: () => answer(0, Ok(pageOf([first, third]))),
    build: build,
    seed: () => readyWith([second], query: 'joao'),
    act: (cubit) async {
      cubit.search('');
      await Future<void>.delayed(const Duration(milliseconds: 30));
    },
    expect: () => [
      const ContractGroupState(),
      readyWith([first, third]),
    ],
  );

  test('the late answer of an older search is dropped', () async {
    final slow = Completer<PageResult>();
    when(
      () => listMyContracts(
        group: ContractListGroup.active,
        page: 0,
        query: 'ana',
      ),
    ).thenAnswer((_) => slow.future);
    answer(0, Ok(pageOf([second])), query: 'bruno');
    final cubit = build();

    cubit.search('ana');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    cubit.search('bruno');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    slow.complete(Ok(pageOf([first])));
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, readyWith([second], query: 'bruno'));
    await cubit.close();
  });

  blocTest<ContractGroupCubit, ContractGroupState>(
    'a page that came empty before the end asks the next one',
    setUp: () {
      answer(0, Ok(pageOf(const [], isLast: false, total: 21)));
      answer(1, Ok(pageOf([first], total: 21)));
    },
    build: build,
    act: (cubit) => cubit.load(),
    skip: 3,
    expect: () => [
      readyWith([first], total: 21, nextPage: 2),
    ],
  );
}
