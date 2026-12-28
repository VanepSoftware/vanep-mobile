import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_search_field.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

void main() {
  late MockListMyContracts listMyContracts;
  late List<String> openedTokens;

  setUpAll(() => registerFallbackValue(ContractListGroup.active));

  setUp(() {
    listMyContracts = MockListMyContracts();
    openedTokens = [];
  });

  void answer(
    ContractListGroup group,
    Result<ContractFailure, ContractListPage> result, {
    String? query,
  }) {
    when(() => listMyContracts(group: group, page: 0, query: query))
        .thenAnswer((_) async => result);
  }

  Ok<ContractFailure, ContractListPage> pageOf(
    List<ContractListItem> items, {
    int? total,
  }) {
    return Ok(
      ContractListPage(
        items: items,
        isLast: true,
        totalElements: total ?? items.length,
      ),
    );
  }

  Future<void> pumpPage(
    WidgetTester tester,
    ContractListGroup group,
    ContractViewer viewer,
  ) async {
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider(
          create: (_) => ContractGroupCubit(
            listMyContracts: listMyContracts,
            group: group,
            searchDelay: Duration.zero,
          )..load(),
          child: ContractGroupPage(
            group: group,
            viewer: viewer,
            onOpenContract: (token) async => openedTokens.add(token),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the driver searches active contracts by student or guardian', (
    tester,
  ) async {
    answer(
      ContractListGroup.active,
      pageOf([
        TestContractListItem(
          token: 'c1',
          clientName: 'Carla Mendes',
          dependentNames: const ['Ana Mendes', 'Pedro Mendes'],
        ),
      ], total: 19),
    );

    await pumpPage(tester, ContractListGroup.active, ContractViewer.driver);

    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.byType(VanepSearchField), findsOneWidget);
    expect(find.text('Buscar aluno ou responsável'), findsOneWidget);
    expect(find.text('19 contratos'), findsOneWidget);
    expect(find.text('Carla Mendes'), findsOneWidget);
    expect(find.text('Ana e Pedro'), findsOneWidget);
  });

  testWidgets('a search without results keeps the total, and can be cleared', (
    tester,
  ) async {
    answer(
      ContractListGroup.active,
      pageOf([TestContractListItem()], total: 19),
    );
    answer(ContractListGroup.active, pageOf(const []), query: 'zz');

    await pumpPage(tester, ContractListGroup.active, ContractViewer.driver);
    await tester.enterText(find.byType(TextField), 'zz');
    await tester.pumpAndSettle();

    expect(find.text('Nenhum contrato encontrado'), findsOneWidget);
    expect(find.text('19 contratos'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Carla Mendes'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);
  });

  testWidgets('the guardian sees no search, and what is in force', (
    tester,
  ) async {
    answer(
      ContractListGroup.active,
      pageOf([TestContractListItem(status: ContractStatus.active)]),
    );

    await pumpPage(tester, ContractListGroup.active, ContractViewer.client);

    expect(find.byType(VanepSearchField), findsNothing);
    expect(find.text('Em vigor'), findsOneWidget);
  });

  testWidgets('an empty closed group says so, without search', (tester) async {
    answer(ContractListGroup.closed, pageOf(const []));

    await pumpPage(tester, ContractListGroup.closed, ContractViewer.driver);

    expect(find.text('Encerrados'), findsOneWidget);
    expect(find.text('Nenhum contrato encerrado'), findsOneWidget);
    expect(
      find.text('Os contratos que terminarem ficam aqui.'),
      findsOneWidget,
    );
    expect(find.byType(VanepSearchField), findsNothing);
  });

  testWidgets('tapping a row opens the contract and reloads after', (
    tester,
  ) async {
    answer(
      ContractListGroup.pending,
      pageOf([TestContractListItem(token: 'c9', clientName: 'Maria Oliveira')]),
    );

    await pumpPage(tester, ContractListGroup.pending, ContractViewer.driver);
    await tester.tap(find.text('Maria Oliveira'));
    await tester.pumpAndSettle();

    expect(openedTokens, ['c9']);
    verify(() => listMyContracts(group: ContractListGroup.pending, page: 0))
        .called(2);
  });

  testWidgets('a failed load offers to try again', (tester) async {
    answer(ContractListGroup.closed, const Err(ContractFailure.network));

    await pumpPage(tester, ContractListGroup.closed, ContractViewer.client);

    expect(find.byType(VanepLoadFailedView), findsOneWidget);
    answer(ContractListGroup.closed, pageOf([TestContractListItem()]));
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('João Pedro'), findsOneWidget);
  });
}
