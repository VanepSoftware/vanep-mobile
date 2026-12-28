import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/client_home/domain/failures/client_home_failure.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_rating_sheet.dart';

import '../../../client_home/client_home_mocks.dart';
import '../../fixtures/client_vans_fixture.dart';
import '../../mocks/client_vans_mocks.dart';
import '../../support/client_vans_harness.dart';

void main() {
  late MockFindDriverRatingAvailability findAvailability;
  late MockRateDriver rateDriver;

  setUp(() {
    findAvailability = MockFindDriverRatingAvailability();
    rateDriver = MockRateDriver();
    getIt.registerFactoryParam<DriverRatingCubit, String, void>(
      (driverToken, _) => DriverRatingCubit(
        findAvailability: findAvailability,
        rateDriver: rateDriver,
        driverToken: driverToken,
      ),
    );
  });

  tearDown(getIt.reset);

  Future<void> openSheet(WidgetTester tester) async {
    useTestScreen(tester);
    await tester.pumpWidget(
      clientVansApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showDriverRatingSheet(context, testClientVan.driver),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  void availabilityIs(DriverRatingAvailability availability) {
    when(() => findAvailability(any()))
        .thenAnswer((_) async => Ok(availability));
  }

  testWidgets('the stars are sent only after being picked', (tester) async {
    availabilityIs(DriverRatingAvailability.open);
    when(() => rateDriver(any(), any()))
        .thenAnswer((_) async => const Ok(null));
    await openSheet(tester);

    expect(find.text('Avaliar Carlos Souza'), findsOneWidget);
    VanepPrimaryButton button() =>
        tester.widget(find.widgetWithText(VanepPrimaryButton, 'Enviar'));
    expect(button().onPressed, isNull);

    await tester.tap(find.byTooltip('4 estrelas'));
    await tester.pump();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(4));

    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();
    verify(() => rateDriver(testClientVan.driver.token, 4)).called(1);
    expect(find.byType(DriverRatingSheet), findsNothing);
    expect(find.text('Avaliação enviada. Obrigado!'), findsOneWidget);
  });

  testWidgets('a failure keeps the sheet with the stars', (tester) async {
    availabilityIs(DriverRatingAvailability.open);
    when(() => rateDriver(any(), any()))
        .thenAnswer((_) async => const Err(ClientHomeFailure.network));
    await openSheet(tester);

    await tester.tap(find.byTooltip('5 estrelas'));
    await tester.pump();
    await tester.tap(find.text('Enviar'));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível enviar sua avaliação.'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(5));
  });

  testWidgets('a driver already rated or too new has no stars', (tester) async {
    availabilityIs(DriverRatingAvailability.alreadyRated);
    await openSheet(tester);
    expect(find.text('Você já avaliou Carlos Souza.'), findsOneWidget);
    expect(find.text('Enviar'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    availabilityIs(DriverRatingAvailability.tooEarly);
    await openSheet(tester);
    expect(
      find.text('Ainda é cedo para avaliar. Tente de novo mais tarde.'),
      findsOneWidget,
    );
  });

  testWidgets('loading again after a failure shows the stars', (tester) async {
    when(() => findAvailability(any()))
        .thenAnswer((_) async => const Err(ClientHomeFailure.network));
    await openSheet(tester);
    expect(find.byType(VanepErrorView), findsOneWidget);

    availabilityIs(DriverRatingAvailability.open);
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('1 estrela'), findsOneWidget);
  });
}
