import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_documents_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_vans_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_schedules_sheet.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_selector.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_skeleton.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../../../../core/phone/phone_mocks.dart';
import '../../../contracts/contracts_fixtures.dart';
import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';
import '../../support/client_vans_harness.dart';

void main() {
  late MockFindMyClientVans findVans;
  late RecordedVanActions recorded;

  setUp(() {
    findVans = MockFindMyClientVans();
    recorded = RecordedVanActions();
  });

  tearDown(getIt.reset);

  void vansAre(List<ClientVan> vans) =>
      when(() => findVans()).thenAnswer((_) async => Ok(vans));

  void vansFail() =>
      when(() => findVans())
          .thenAnswer((_) async => const Err(ClientVansFailure.network));

  Future<ClientVansCubit> pumpPage(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    Size size = testPhoneSize,
    double textScale = 1,
  }) async {
    useTestScreen(tester, size);
    final cubit = ClientVansCubit(findMyClientVans: findVans);
    addTearDown(cubit.close);
    unawaited(cubit.loadVans());
    await tester.pumpWidget(
      clientVansApp(
        brightness: brightness,
        textScale: textScale,
        BlocProvider<ClientVansCubit>.value(
          value: cubit,
          child: ClientVansPage(
            actions: recorded.actions,
            clock: () => testVansNow,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    return cubit;
  }

  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('the van in force shows four cards in order, one at a time', (
    tester,
  ) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    expect(find.text('Vans'), findsNothing);
    for (final cardText in [
      'Sprinter 415',
      'Próxima viagem',
      'Pagamento',
      'Fim do contrato',
    ]) {
      expect(find.text(cardText), findsOneWidget, reason: cardText);
      await tester.drag(find.byType(VanepCardDeck), const Offset(-250, 0));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the selector switches the van and tells about the others', (
    tester,
  ) async {
    vansAre([testClientVan, testVanAwaitingYou()]);
    await pumpPage(tester);
    ClientVanSwitchIcon switchIcon() =>
        tester.widget(find.byType(ClientVanSwitchIcon));
    expect(switchIcon().showsPending, isTrue);

    await tester.tap(find.byType(ClientVanSelector));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rita Moraes'));
    await tester.pumpAndSettle();

    expect(find.text('Rita Moraes'), findsOneWidget);
    expect(find.text('Falta você assinar'), findsOneWidget);
    expect(switchIcon().showsPending, isFalse);
  });

  testWidgets('a screen reader reads the selector apart from the card', (
    tester,
  ) async {
    vansAre([testVanAwaitingYou()]);
    await pumpPage(tester);

    expect(
      find.bySemanticsLabel('Rita Moraes. Escolher outra van.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('^Falta você assinar')),
      findsOneWidget,
    );
  });

  testWidgets('another van is looked for from the selector', (tester) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    await tester.tap(find.byType(ClientVanSelector));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contratar nova van'));
    await tester.pumpAndSettle();

    expect(recorded.calls, ['search']);
  });

  testWidgets('switching the van starts its cards from the first one', (
    tester,
  ) async {
    final otherVan = testVan(token: 'link-other', driverName: 'Rita Moraes');
    vansAre([testClientVan, otherVan]);
    final cubit = await pumpPage(tester);
    await tester.drag(find.byType(VanepCardDeck), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(find.text('Próxima viagem'), findsOneWidget);

    cubit.selectVan('link-other');
    await tester.pumpAndSettle();

    expect(find.text('Sprinter 415'), findsOneWidget);
  });

  testWidgets('talks to the driver and opens the contract', (tester) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    await tapVisible(tester, find.byTooltip('Conversar com motorista'));
    await tapVisible(tester, find.text('Contrato'));

    expect(recorded.calls, [
      'chat ${testClientVan.token}',
      'contract ${testClientVan.contract!.token}',
    ]);
  });

  testWidgets('calls the driver only when there is a phone', (tester) async {
    final caller = MockPhoneCaller();
    when(() => caller.callPhone(any())).thenAnswer((_) async => true);
    getIt.registerSingleton<PhoneCaller>(caller);
    vansAre([testClientVan]);
    await pumpPage(tester);

    await tapVisible(tester, find.byTooltip('Ligar para Carlos Souza'));
    verify(() => caller.callPhone('(11) 98765-4321')).called(1);

    vansAre([testVan(phone: null)]);
    await pumpPage(tester);
    expect(find.byIcon(Icons.phone_outlined), findsNothing);
  });

  testWidgets('what has no back yet opens as coming soon', (tester) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    for (final feature in [
      'Avisar falta',
      'Ajustar parada',
      'Pagamentos',
      'Histórico',
      'Cancelar contrato',
    ]) {
      await tapVisible(tester, find.text(feature));
      expect(find.text('Em breve'), findsOneWidget, reason: feature);
      Navigator.of(tester.element(find.text('Em breve'))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the schedules open over the van', (tester) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    await tapVisible(tester, find.text('Horários'));

    expect(find.byType(ClientVanSchedulesSheet), findsOneWidget);
  });

  testWidgets('the documents are the ones of the contract', (tester) async {
    final findCredentials = MockFindContractCredentials();
    when(() => findCredentials(any()))
        .thenAnswer((_) async => const Ok(testContractCredentials));
    getIt.registerFactoryParam<ContractCredentialsCubit, String, void>(
      (token, _) => ContractCredentialsCubit(
        findContractCredentials: findCredentials,
        contractToken: token,
      ),
    );
    vansAre([testClientVan]);
    await pumpPage(tester);

    await tapVisible(tester, find.text('Documentos'));

    expect(find.byType(ClientVanDocumentsPage), findsOneWidget);
    expect(
      find.text('Carlos Souza · Mercedes-Benz Sprinter 415'),
      findsOneWidget,
    );
    verify(() => findCredentials(testClientVan.contract!.token)).called(1);
  });

  testWidgets('without vans it leads to the search', (tester) async {
    vansAre([]);
    await pumpPage(tester);

    expect(find.text('Vans'), findsOneWidget);
    expect(find.text('Nenhuma van por aqui'), findsOneWidget);
    await tester.tap(find.text('Buscar vans'));
    expect(recorded.calls, ['search']);
  });

  testWidgets('shows the skeleton until the vans arrive', (tester) async {
    final pending = Completer<Result<ClientVansFailure, List<ClientVan>>>();
    when(() => findVans()).thenAnswer((_) => pending.future);
    await pumpPage(tester);
    expect(find.byType(ClientVansSkeleton), findsOneWidget);

    pending.complete(Ok([testClientVan]));
    await tester.pump();
    await tester.pump();
    expect(find.text('Carlos Souza'), findsWidgets);
  });

  testWidgets('a failure can be tried again', (tester) async {
    vansFail();
    await pumpPage(tester);
    expect(find.byType(VanepErrorView), findsOneWidget);
    expect(find.text('Não foi possível carregar suas vans.'), findsOneWidget);

    vansAre([testClientVan]);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('Carlos Souza'), findsWidgets);
  });

  testWidgets('a refresh that fails keeps the van and says so', (tester) async {
    vansAre([testClientVan]);
    await pumpPage(tester);

    vansFail();
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Carlos Souza'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('Não foi possível carregar suas vans.'),
      ),
      findsOneWidget,
    );
  });

  group('fits', () {
    final vans = {
      'in force': testVan(
        driverName: 'Maximiliano Albuquerque de Vasconcelos',
        passengers: [
          for (final name in ['Maximiliano', 'Guilhermina', 'Wellington'])
            testPassenger(name, schoolName: 'Colégio Estadual $name Machado'),
        ],
      ),
      'to be signed': testVanAwaitingYou(driverName: 'Maximiliano Albuquerque'),
      'signed': testVan(
        status: ContractStatus.signed,
        startsOn: DateTime(2027, 2),
        endsOn: DateTime(2027, 12, 17),
      ),
      'suspended': testVan(status: ContractStatus.suspended),
      'closed': testVan(
        status: ContractStatus.ended,
        endsOn: DateTime(2026, 9, 30),
      ),
    };

    for (final MapEntry(key: name, value: van) in vans.entries) {
      for (final brightness in Brightness.values) {
        testWidgets('$name on a small ${brightness.name} screen, large text', (
          tester,
        ) async {
          vansAre([van]);
          await pumpPage(
            tester,
            brightness: brightness,
            size: testSmallPhoneSize,
            textScale: 2,
          );

          final decks = find.byType(VanepCardDeck);
          if (decks.evaluate().isNotEmpty) {
            for (var turn = 0; turn < 3; turn++) {
              await tester.drag(decks, const Offset(-200, 0));
              await tester.pumpAndSettle();
            }
          }
          await tester.drag(find.byType(ListView), const Offset(0, -3000));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
