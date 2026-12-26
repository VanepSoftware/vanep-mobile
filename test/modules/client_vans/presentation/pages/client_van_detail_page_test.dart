import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';
import '../../support/client_vans_harness.dart';

void main() {
  late MockClientVansCubit cubit;
  late StreamController<ClientVansState> states;
  late RecordedVanActions recorded;

  setUp(() {
    cubit = MockClientVansCubit();
    states = StreamController<ClientVansState>.broadcast();
    recorded = RecordedVanActions();
    addTearDown(states.close);
  });

  ClientVansState loadedWith(List<ClientVan> vans) =>
      ClientVansState(status: ClientVansStatus.loaded, vans: vans);

  Future<void> openVan(WidgetTester tester, List<ClientVan> vans) async {
    useTestScreen(tester);
    whenListen(cubit, states.stream, initialState: loadedWith(vans));
    await tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openClientVanDetail(
                context,
                vansCubit: cubit,
                vanToken: 'link-2',
                actions: recorded.actions,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the chosen van without the selector', (tester) async {
    await openVan(tester, [
      testClientVan,
      testVanAwaitingYou(deadlineAt: DateTime(2100)),
    ]);

    expect(find.text('Van de Rita'), findsOneWidget);
    expect(find.text('Júlia'), findsOneWidget);
    expect(find.byIcon(Icons.unfold_more_rounded), findsNothing);
    await tester.tap(find.text('Revisar e assinar'));
    expect(recorded.calls, ['contract contract-of-link-2']);
  });

  testWidgets('follows the van and keeps it when it leaves the list', (
    tester,
  ) async {
    await openVan(tester, [testVanAwaitingYou(deadlineAt: DateTime(2100))]);

    states.add(
      loadedWith([testVan(token: 'link-2', status: ContractStatus.suspended)]),
    );
    await tester.pumpAndSettle();
    expect(find.text('Transporte suspenso'), findsOneWidget);

    states.add(loadedWith([testClientVan]));
    await tester.pumpAndSettle();
    expect(find.text('Transporte suspenso'), findsOneWidget);
    verifyNever(() => cubit.loadVans());
  });
}
