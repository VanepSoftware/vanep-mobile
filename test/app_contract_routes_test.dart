import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';

import 'app_negotiation_routes_test.dart' show negotiationRouteHarness;
import 'modules/contracts/contracts_fixtures.dart';
import 'modules/contracts/contracts_mocks.dart';

void main() {
  late List<String> openedTokens;

  setUp(() {
    openedTokens = [];
    final cubit = MockContractDetailCubit();
    whenListen(
      cubit,
      const Stream<ContractDetailState>.empty(),
      initialState: ContractDetailState(
        status: ContractDetailStatus.ready,
        contract: TestContract(
          token: 'c1',
          status: ContractStatus.awaitingSignatures,
          items: const [TestContractItem()],
        ),
        summary: TestContractSummary(),
      ),
    );
    when(cubit.load).thenAnswer((_) async {});
    getIt.registerFactoryParam<ContractDetailCubit, String, void>((token, _) {
      openedTokens.add(token);
      return cubit;
    });
  });

  tearDown(getIt.reset);

  Future<void> openContract(WidgetTester tester) async {
    tester.view.physicalSize = const Size(430, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.client,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openClientContract(context, 'c1'),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens the contract of the token for the client', (tester) async {
    await openContract(tester);

    expect(find.byType(ContractDetailPage), findsOneWidget);
    expect(openedTokens, ['c1']);
  });

  testWidgets('the highlighted clauses open their page', (tester) async {
    await openContract(tester);

    await tester.tap(find.text('Cláusulas em destaque'));
    await tester.pumpAndSettle();

    expect(find.byType(ContractClausesPage), findsOneWidget);
  });

  testWidgets('refusing is coming soon and changes nothing', (tester) async {
    await openContract(tester);

    await tester.tap(find.text('Recusar contrato'));
    await tester.pumpAndSettle();

    expect(find.byType(VanepComingSoonPage), findsOneWidget);
  });
}
