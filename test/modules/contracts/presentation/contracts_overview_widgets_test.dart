import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contracts_overview_widgets.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

List<ContractListItem> guardians(
  String prefix,
  int count,
  ContractStatus status,
) {
  return [
    for (var i = 0; i < count; i++)
      TestContractListItem(
        token: '$prefix$i',
        status: status,
        clientName: 'Responsável $prefix$i',
      ),
  ];
}

void main() {
  late MockCountMyContracts countMyContracts;
  late MockListMyContracts listMyContracts;
  late List<String> opened;

  setUpAll(() => registerFallbackValue(ContractListGroup.active));

  setUp(() {
    countMyContracts = MockCountMyContracts();
    listMyContracts = MockListMyContracts();
    opened = [];
  });

  void answer({
    required int pending,
    required int active,
    required int closed,
  }) {
    when(() => countMyContracts()).thenAnswer(
      (_) async => Ok(
        ContractListCounts(pending: pending, active: active, closed: closed),
      ),
    );
    for (final (group, total, status) in [
      (ContractListGroup.pending, pending, ContractStatus.awaitingSignatures),
      (ContractListGroup.active, active, ContractStatus.active),
    ]) {
      final items = guardians(group.name, total.clamp(0, 20), status);
      when(() => listMyContracts(group: group, page: 0)).thenAnswer(
        (_) async => Ok(
          ContractListPage(
            items: items,
            isLast: total <= 20,
            totalElements: total,
          ),
        ),
      );
    }
  }

  Future<void> pumpSegment(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider(
              create: (_) => ContractsOverviewCubit(
                countMyContracts: countMyContracts,
                listMyContracts: listMyContracts,
              )..loadOnce(),
              child: ContractsOverviewSection(
                viewer: ContractViewer.driver,
                onOpenContract: (token) async => opened.add(token),
                onOpenGroup: (group) async => opened.add(group.name),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows pending, active and the closed card', (tester) async {
    answer(pending: 2, active: 3, closed: 4);

    await pumpSegment(tester);

    expect(find.text('Pendentes'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Em vigor'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('Responsável pending1'), findsOneWidget);
    expect(find.text('Responsável active2'), findsOneWidget);
    expect(find.text('Encerrados'), findsOneWidget);
    expect(find.textContaining('Ver todos'), findsNothing);
  });

  testWidgets('more than 5 active shows 5 rows and see all', (tester) async {
    answer(pending: 0, active: 19, closed: 0);

    await pumpSegment(tester);

    expect(find.text('Responsável active4'), findsOneWidget);
    expect(find.text('Responsável active5'), findsNothing);
    expect(find.text('Encerrados'), findsNothing);
    await tester.tap(find.text('Ver todos os 19 em andamento'));
    await tester.pumpAndSettle();

    expect(opened, ['active']);
    verify(() => countMyContracts()).called(2);
  });

  testWidgets('the driver reads the contracts about to start apart', (
    tester,
  ) async {
    final today = DateTime.now();
    answer(pending: 0, active: 3, closed: 0);
    when(() => listMyContracts(group: ContractListGroup.active, page: 0))
        .thenAnswer(
          (_) async => Ok(
            ContractListPage(
              items: [
                TestContractListItem(
                  token: 'soon',
                  status: ContractStatus.signed,
                  clientName: 'Maria Oliveira',
                  startsOn: DateTime(today.year, today.month, today.day + 40),
                ),
                TestContractListItem(
                  token: 'running1',
                  status: ContractStatus.active,
                  clientName: 'Carla Mendes',
                ),
                TestContractListItem(
                  token: 'running2',
                  status: ContractStatus.active,
                  clientName: 'Paula Lima',
                ),
              ],
              isLast: true,
              totalElements: 3,
            ),
          ),
        );

    await pumpSegment(tester);

    expect(find.text('Início em breve'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Em vigor'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Maria Oliveira')).dy,
      lessThan(tester.getTopLeft(find.text('Em vigor')).dy),
    );
    final soon = DateTime(today.year, today.month, today.day + 40);
    final day = '${soon.day}'.padLeft(2, '0');
    final month = '${soon.month}'.padLeft(2, '0');
    expect(find.text('Início $day/$month'), findsOneWidget);
  });

  testWidgets('a group longer than one page stays in one section', (
    tester,
  ) async {
    answer(pending: 0, active: 25, closed: 0);

    await pumpSegment(tester);

    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('Em vigor'), findsNothing);
    expect(find.text('Ver todos os 25 em andamento'), findsOneWidget);
  });

  testWidgets('without pending the section is hidden', (tester) async {
    answer(pending: 0, active: 5, closed: 1);

    await pumpSegment(tester);

    expect(find.text('Pendentes'), findsNothing);
    expect(find.text('Em vigor'), findsOneWidget);
  });

  testWidgets('a group whose rows are gone by the time they load is hidden', (
    tester,
  ) async {
    answer(pending: 0, active: 2, closed: 0);
    when(() => countMyContracts()).thenAnswer(
      (_) async =>
          const Ok(ContractListCounts(pending: 1, active: 2, closed: 0)),
    );
    when(
      () => listMyContracts(group: ContractListGroup.pending, page: 0),
    ).thenAnswer(
      (_) async =>
          const Ok(ContractListPage(items: [], isLast: true, totalElements: 0)),
    );

    await pumpSegment(tester);

    expect(find.text('Pendentes'), findsNothing);
    expect(find.text('Em vigor'), findsOneWidget);
  });

  testWidgets('without contracts it says so', (tester) async {
    answer(pending: 0, active: 0, closed: 0);

    await pumpSegment(tester);

    expect(find.text('Nenhum contrato ainda'), findsOneWidget);
    expect(find.text('Encerrados'), findsNothing);
  });

  testWidgets('opening a pending contract reloads the overview after', (
    tester,
  ) async {
    answer(pending: 1, active: 0, closed: 0);

    await pumpSegment(tester);
    await tester.tap(find.text('Responsável pending0'));
    await tester.pumpAndSettle();

    expect(opened, ['pending0']);
    verify(() => countMyContracts()).called(2);
  });

  testWidgets('the closed card opens the closed group', (tester) async {
    answer(pending: 0, active: 1, closed: 2);

    await pumpSegment(tester);
    await tester.tap(find.text('Encerrados'));
    await tester.pumpAndSettle();

    expect(opened, ['closed']);
  });
}
