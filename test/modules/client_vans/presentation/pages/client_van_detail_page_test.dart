import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_documents_page.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_hero_card.dart';

import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';
import '../../../contracts/contracts_fixtures.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: VanepTheme.light(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: child,
    );
  }

  late MockFindContractCredentials findCredentials;

  setUp(() {
    findCredentials = MockFindContractCredentials();
    when(() => findCredentials(any()))
        .thenAnswer((_) async => Ok(testContractCredentials));
    getIt.registerFactoryParam<ContractCredentialsCubit, String, void>(
      (token, _) => ContractCredentialsCubit(
        findContractCredentials: findCredentials,
        contractToken: token,
      ),
    );
  });

  tearDown(() => getIt.unregister<ContractCredentialsCubit>());

  testWidgets(
    'displays prototype hero card, grouped sections, and interactive sheets',
    (tester) async {
      var chatTapped = false;
      await tester.pumpWidget(
        wrap(
          ClientVanDetailPage(
            van: testClientVan,
            onChatWithDriver: () => chatTapped = true,
          ),
        ),
      );

      expect(find.byType(ClientVanHeroCard), findsOneWidget);
      expect(find.text('Contrato ativo'), findsOneWidget);
      expect(find.text('Mercedes-Benz Sprinter 415 CDI'), findsWidgets);
      expect(find.text('ABC-4E21'), findsOneWidget);
      expect(find.text('Carlos Alberto Silva'), findsOneWidget);
      expect(find.text('4,9'), findsOneWidget);
      expect(find.textContaining('15 lugares'), findsNothing);

      await tester.tap(find.byTooltip('Conversar com motorista'));
      await tester.pump();
      expect(chatTapped, isTrue);

      await tester.tap(find.byTooltip('Ligar para Carlos Alberto Silva'));
      await tester.pumpAndSettle();
      expect(find.text('Telefone do motorista'), findsOneWidget);
      expect(find.text('(11) 98765-4321'), findsOneWidget);
      await tester.tap(find.text('Copiar número'));
      await tester.pumpAndSettle();

      expect(find.text('Na van'), findsOneWidget);
      expect(find.text('Lucas Silva'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Horários e paradas'));
      await tester.pumpAndSettle();
      expect(find.text('Colégio Santo Agostinho'), findsWidgets);
      expect(find.text('Rua das Flores, 123 - Jardins'), findsOneWidget);
      expect(find.text('Ida: 06:40 · Volta: 12:10'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();

      expect(find.text('Vencimento todo dia 5'), findsNothing);
      expect(find.text('Hoje ou em dias futuros'), findsNothing);
      expect(
        find.text('Aviso de 30 dias e multa de 10% do saldo'),
        findsNothing,
      );

      expect(find.text('Segurança'), findsOneWidget);
      expect(find.text('Cancelar contrato'), findsOneWidget);

      await tester.tap(find.text('Documentos'));
      await tester.pumpAndSettle();
      expect(find.byType(ClientVanDocumentsPage), findsOneWidget);
      expect(find.text('CNH para transporte escolar'), findsOneWidget);
      verify(() => findCredentials(testClientVan.contract!.token)).called(1);
      Navigator.of(tester.element(find.byType(ClientVanDocumentsPage))).pop();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Avisar falta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Avisar falta'));
      await tester.pumpAndSettle();
      expect(find.text('Em breve'), findsOneWidget);
    },
  );

  testWidgets('a student on the van opens the detail of the contract', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(ClientVanDetailPage(van: testClientVan)));

    expect(find.text('Colégio Santo Agostinho'), findsNothing);

    await tester.ensureVisible(find.text('Lucas Silva'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lucas Silva'));
    await tester.pumpAndSettle();

    expect(find.text('Contrato com Carlos Alberto Silva'), findsOneWidget);
    expect(find.text('Colégio Santo Agostinho'), findsOneWidget);
    expect(find.text('Dias e trechos'), findsOneWidget);
  });

  testWidgets('handles pending van without dependents or contract gracefully', (
    tester,
  ) async {
    const emptyVan = ClientVan(
      token: 'link-empty',
      status: 'PENDING',
      driver: ClientVanDriver(token: 'drv-empty', name: 'Gustavo Santos'),
      vehicle: ClientVanVehicle(
        token: 'veh-empty',
        brand: 'Fiat',
        model: 'Ducato',
        manufactureYear: 2023,
        color: 'Branca',
        capacity: 15,
      ),
    );

    await tester.pumpWidget(wrap(const ClientVanDetailPage(van: emptyVan)));

    expect(find.text('Contrato pendente'), findsOneWidget);
    expect(
      find.text('Nenhum dependente vinculado a esta van ainda.'),
      findsOneWidget,
    );

    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Contrato pendente de ativação'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Segurança'), findsOneWidget);
    expect(find.text('Documentos'), findsNothing);
  });

  testWidgets('translates SchoolShift values into localized labels', (
    tester,
  ) async {
    const apiVan = ClientVan(
      token: 'link-api',
      status: 'ACTIVE',
      driver: ClientVanDriver(token: 'drv-api', name: 'Fabio Teixeira'),
      vehicle: ClientVanVehicle(
        token: 'veh-api',
        brand: 'Mercedes-Benz',
        model: 'Sprinter 415',
        manufactureYear: 2021,
        color: 'Branca',
        capacity: 15,
      ),
      dependents: [
        ClientVanDependent(
          token: 'dep-api',
          name: 'Lucas Souza',
          schoolName: 'Escola Municipal Seed',
          pickupAddress: 'Rua das Acácias, 250',
          shift: SchoolShift.afternoon,
          pickupTime: '06:40:00',
          returnTime: '12:10:00',
        ),
      ],
    );

    await tester.pumpWidget(wrap(const ClientVanDetailPage(van: apiVan)));

    await tester.ensureVisible(find.text('Horários e paradas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horários e paradas'));
    await tester.pumpAndSettle();

    expect(find.text('Tarde'), findsOneWidget);
    expect(find.textContaining('AFTERNOON'), findsNothing);
  });

  testWidgets('omits the vehicle banner and a missing shift', (tester) async {
    final partialVan = ClientVan(
      token: 'link-partial',
      status: 'ACTIVE',
      driver: const ClientVanDriver(token: 'drv-partial', name: 'Marcos Silva'),
      contract: TestContract(token: 'ctr-partial'),
      dependents: const [
        ClientVanDependent(
          token: 'dep-partial',
          name: 'Sofia Costa',
          schoolName: 'Colégio Central',
          pickupAddress: '',
        ),
      ],
    );

    await tester.pumpWidget(wrap(ClientVanDetailPage(van: partialVan)));

    expect(find.text('Marcos Silva'), findsWidgets);
    expect(find.textContaining('Van Escolar'), findsNothing);
    expect(find.text('Manhã'), findsNothing);
  });

  testWidgets('the contract row opens the contract of the van', (tester) async {
    final opened = <String>[];
    final van = ClientVan(
      token: 'link-1',
      status: 'ACTIVE',
      driver: const ClientVanDriver(token: 'drv-1', name: 'Marcos Silva'),
      contract: TestContract(token: 'contract-of-van'),
    );

    await tester.pumpWidget(
      wrap(ClientVanDetailPage(van: van, onContractTapped: opened.add)),
    );
    await tester.scrollUntilVisible(
      find.text('Contrato'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Contrato'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Contrato'));
    await tester.pumpAndSettle();

    expect(opened, ['contract-of-van']);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
