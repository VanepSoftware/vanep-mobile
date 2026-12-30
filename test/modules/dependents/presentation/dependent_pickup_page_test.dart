import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_map_placeholder.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/dependent_draft.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_pickup_page.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/entities/cep_lookup.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/failures/cep_failure.dart';

import '../../auth/personal_address_fixture.dart';
import '../../ibge_locations/ibge_locations_fixture.dart';
import '../dependents_fixtures.dart';
import '../dependents_mocks.dart';
import 'dependents_page_harness.dart';

const anaWithAddress = TestDependent(
  token: 'dep-ana',
  name: 'Ana Oliveira',
  address: TestDependentAddress(complement: 'Casa'),
);

const anaWithoutAddress = TestDependent(token: 'dep-ana', name: 'Ana Oliveira');

void main() {
  late DependentEditorDoubles doubles;
  Dependent? result;

  setUpAll(registerDependentWidgetFallbacks);

  setUp(() {
    doubles = DependentEditorDoubles()..register();
    result = null;
  });

  tearDown(getIt.reset);

  Future<void> openEditor(WidgetTester tester, Dependent dependent) {
    return pumpAndOpen(
      tester,
      dependentsHarness(MockDependentsCubit(), (context) async {
        result = await openDependentPickup(context, dependent: dependent);
      }),
    );
  }

  testWidgets('shows the static map with the adjust chip', (tester) async {
    await openEditor(tester, anaWithAddress);

    expect(find.text('Embarque'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.byType(VanepMapPlaceholder), findsOneWidget);
    expect(find.text('Ajustar no mapa'), findsOneWidget);
  });

  testWidgets('tapping adjust on map changes nothing', (tester) async {
    await openEditor(tester, anaWithAddress);

    await tester.tap(find.text('Ajustar no mapa'));
    await tester.pumpAndSettle();

    expect(find.byType(DependentPickupPage), findsOneWidget);
    expect(find.text('QNL 5 Conjunto A'), findsOneWidget);
    expect(
      tester
          .widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('opens with the saved address in the form', (tester) async {
    await openEditor(tester, anaWithAddress);

    expect(find.text('72120-120'), findsOneWidget);
    expect(find.text('QNL 5 Conjunto A'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Casa'), findsOneWidget);
    expect(find.textContaining('Taguatinga'), findsOneWidget);
  });

  testWidgets('a new address from the cep is saved and handed back', (
    tester,
  ) async {
    when(() => doubles.lookupCep(any()))
        .thenAnswer((_) async => Ok<CepFailure, CepLookup>(fakeCepLookup()));
    doubles.updateReturns(anaWithAddress);
    await openEditor(tester, anaWithoutAddress);

    await tester.enterText(fieldLabeled('CEP'), '72120120');
    await tester.pumpAndSettle();
    await tester.enterText(fieldLabeled('Número'), '10');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final draft =
        verify(
              () => doubles.updateDependent(
                snapshot: anaWithoutAddress,
                draft: captureAny(named: 'draft'),
              ),
            ).captured.single
            as DependentDraft;
    expect(draft.address.zipCode, '72120120');
    expect(draft.address.number, '10');
    expect(result, anaWithAddress);
    expect(find.byType(DependentPickupPage), findsNothing);
  });

  testWidgets('offers the profile address and fills the form with it', (
    tester,
  ) async {
    when(() => doubles.findMyAddress())
        .thenAnswer((_) async => Ok(fakePersonalAddress()));
    await openEditor(tester, anaWithoutAddress);

    expect(find.text('Usar o endereço do meu perfil'), findsOneWidget);
    expect(find.textContaining('QND 12, 10'), findsOneWidget);
    final card = find.byType(DependentUseProfileAddressCard);
    Finder inCard(Finder matching) =>
        find.descendant(of: card, matching: matching);
    expect(inCard(find.byIcon(Icons.home)), findsOneWidget);
    expect(inCard(find.byIcon(Icons.chevron_right)), findsOneWidget);
    expect(
      tester.widget<VanepCard>(inCard(find.byType(VanepCard))).color,
      VanepPalette.light.infoSurface,
    );

    await tester.tap(find.text('Usar o endereço do meu perfil'));
    await tester.pumpAndSettle();

    expect(find.text('72120-120'), findsOneWidget);
    expect(find.text('QND 12'), findsOneWidget);
    expect(find.text('Usar o endereço do meu perfil'), findsNothing);
    expect(
      tester
          .widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('does not offer it when the user has no registered address', (
    tester,
  ) async {
    await openEditor(tester, anaWithoutAddress);

    expect(find.text('Usar o endereço do meu perfil'), findsNothing);
  });

  group('under contract', () {
    const notice = 'Para mudar o endereço, solicite uma alteração no contrato.';

    for (final target in ['CEP', 'QNL 5 Conjunto A', 'Ajustar no mapa']) {
      testWidgets('tapping $target opens the notice', (tester) async {
        registerContractWith(anaWithAddress);
        await openEditor(tester, anaWithAddress);

        await tester.tap(find.text(target), warnIfMissed: false);
        await expectContractNotice(tester, notice);

        expect(find.text('QNL 5 Conjunto A'), findsOneWidget);
        expect(tester.testTextInput.isVisible, isFalse);
      });
    }

    testWidgets('the locked save explains why', (tester) async {
      registerContractWith(anaWithAddress);
      await openEditor(tester, anaWithAddress);

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      await tester.tap(find.text('Salvar'));
      await expectContractNotice(tester, notice);
    });

    testWidgets('does not offer the profile address', (tester) async {
      registerContractWith(anaWithAddress);
      when(() => doubles.findMyAddress())
          .thenAnswer((_) async => Ok(fakePersonalAddress()));
      await openEditor(tester, anaWithAddress);

      expect(find.byType(DependentUseProfileAddressCard), findsNothing);
      verifyNever(() => doubles.findMyAddress());
    });
  });
}
