import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_counts.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/client_contracts_page.dart';

import '../../../core/ui/localized_harness.dart';
import '../contracts_fixtures.dart';
import '../contracts_mocks.dart';

final now = DateTime.utc(2026, 12, 12, 12);

final pedro = TestContractListItem(
  token: 'pedro',
  status: ContractStatus.awaitingSignatures,
  driverName: 'João Pedro',
  dependentNames: const ['Pedro Lima'],
  signatureStatus: SignatureStatus.awaitingClient,
  signatureDeadlineAt: now.add(const Duration(hours: 41)),
);

final ana = TestContractListItem(
  token: 'ana',
  driverName: 'Carlos Souza',
  dependentNames: const ['Ana Lima'],
);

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

  void answerCounts(int pending, int active, int closed) {
    when(() => countMyContracts()).thenAnswer(
      (_) async => Ok(
        ContractListCounts(pending: pending, active: active, closed: closed),
      ),
    );
  }

  void answer(ContractListGroup group, List<ContractListItem> items) {
    when(() => listMyContracts(group: group, page: 0)).thenAnswer(
      (_) async => Ok(
        ContractListPage(
          items: items,
          isLast: true,
          totalElements: items.length,
        ),
      ),
    );
  }

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider(
          create: (_) => ClientContractsCubit(
            countMyContracts: countMyContracts,
            listMyContracts: listMyContracts,
          )..load(),
          child: ClientContractsPage(
            now: () => now,
            onOpenContract: (token) async => opened.add(token),
            onOpenGroup: (group) async => opened.add(group.name),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('in progress lists the pending before the active', (
    tester,
  ) async {
    answerCounts(1, 1, 0);
    answer(ContractListGroup.pending, [pedro]);
    answer(ContractListGroup.active, [ana]);

    await pumpPage(tester);

    expect(find.text('Contratos'), findsOneWidget);
    expect(find.text('Em andamento'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('João Pedro · faltam 41 h'), findsOneWidget);
    expect(find.text('Assinar'), findsOneWidget);
    expect(find.text('Carlos Souza'), findsOneWidget);
    expect(find.text('Ativo'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Pedro')).dy,
      lessThan(tester.getTopLeft(find.text('Ana')).dy),
    );
    expect(find.text('Encerrados'), findsNothing);
  });

  testWidgets('only closed contracts show just the closed card', (
    tester,
  ) async {
    answerCounts(0, 0, 3);

    await pumpPage(tester);

    expect(find.text('Em andamento'), findsNothing);
    await tester.tap(find.text('Encerrados'));
    await tester.pumpAndSettle();

    expect(opened, ['closed']);
  });

  testWidgets('without contracts it says so', (tester) async {
    answerCounts(0, 0, 0);

    await pumpPage(tester);

    expect(find.text('Nenhum contrato ainda'), findsOneWidget);
  });

  testWidgets('refusing and coming back reloads the screen', (tester) async {
    answerCounts(1, 0, 0);
    answer(ContractListGroup.pending, [pedro]);

    await pumpPage(tester);
    answerCounts(0, 0, 1);
    await tester.tap(find.text('Pedro'));
    await tester.pumpAndSettle();

    expect(opened, ['pedro']);
    expect(find.text('Pedro'), findsNothing);
    expect(find.text('Encerrados'), findsOneWidget);
  });

  testWidgets('a failed load offers to try again', (tester) async {
    when(() => countMyContracts())
        .thenAnswer((_) async => const Err(ContractFailure.network));

    await pumpPage(tester);

    expect(
      find.text('Não foi possível carregar os contratos.'),
      findsOneWidget,
    );
    answerCounts(0, 0, 0);
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum contrato ainda'), findsOneWidget);
  });
}
