import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_contract_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_payment_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_vehicle_card.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';

import '../../../../core/media/media_mocks.dart';
import '../../../contracts/contracts_fixtures.dart';
import '../../fixtures/client_vans_fixture.dart';
import '../../support/client_vans_harness.dart';

void main() {
  group('van', () {
    late MockApiImageLoader loader;

    setUp(() {
      loader = MockApiImageLoader();
      when(() => loader.loadBytes(any()))
          .thenAnswer((_) => Completer<Uint8List>().future);
    });

    Future<void> pumpVehicle(WidgetTester tester, ContractVehicle? vehicle) {
      return tester.pumpWidget(
        RepositoryProvider<ApiImageLoader>.value(
          value: loader,
          child: clientVanCardApp(
            ClientVanVehicleCard(vehicle: vehicle, driverName: 'Carlos Souza'),
          ),
        ),
      );
    }

    testWidgets('shows the model, the color and the plate', (tester) async {
      await pumpVehicle(tester, const TestContractVehicle());

      expect(find.text('Sprinter 415'), findsOneWidget);
      expect(find.text('Branca'), findsOneWidget);
      expect(find.text('SDF4E21'), findsOneWidget);
      expect(
        tester.widget<VanepIllustration>(find.byType(VanepIllustration)).asset,
        VanepIllustrationAsset.vanWhite,
      );
      expect(find.byTooltip('Ver fotos da van'), findsNothing);
    });

    testWidgets('the photo of the side comes first and opens the photos', (
      tester,
    ) async {
      await pumpVehicle(
        tester,
        const TestContractVehicle(
          photoFrontUrl: '/photos/front',
          photoSideUrl: '/photos/side',
        ),
      );
      expect(find.byType(VanepIllustration), findsOneWidget);

      await tester.tap(find.byTooltip('Ver fotos da van'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final viewer = tester.widget<DriverPhotoViewerPage>(
        find.byType(DriverPhotoViewerPage),
      );
      expect(
        [for (final photo in viewer.photos) photo.url],
        ['/photos/side', '/photos/front'],
      );
      expect(
        [for (final photo in viewer.photos) photo.title],
        ['Lateral', 'Frente'],
      );
    });

    testWidgets('a photo that fails gives place to the drawing', (
      tester,
    ) async {
      when(() => loader.loadBytes(any())).thenThrow(Exception('offline'));

      await pumpVehicle(
        tester,
        const TestContractVehicle(photoSideUrl: '/photos/side'),
      );
      await tester.pump();

      expect(find.byType(VanepIllustration), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a contract without van says who defines it', (tester) async {
      await pumpVehicle(tester, null);

      expect(find.text('Van a definir'), findsOneWidget);
      expect(find.text('Carlos Souza ainda não informou'), findsOneWidget);
    });
  });

  testWidgets('the payment shows the installment and the due day', (
    tester,
  ) async {
    await tester.pumpWidget(
      clientVanCardApp(ClientVanPaymentCard(contract: testClientVan.contract!)),
    );

    expect(find.text('R\$\u00a0540'), findsOneWidget);
    expect(find.text('Vence dia 10'), findsOneWidget);
    expect(find.text('11 parcelas'), findsOneWidget);
    expect(find.text('Total R\$\u00a05.940'), findsOneWidget);
  });

  group('contract', () {
    final contract = testClientVan.contract!;

    Future<void> pumpContract(WidgetTester tester, DateTime now) {
      return tester.pumpWidget(
        clientVanCardApp(ClientVanContractCard(contract: contract, now: now)),
      );
    }

    testWidgets('shows until when it goes', (tester) async {
      await pumpContract(tester, testVansNow);

      expect(find.text('Em vigor'), findsOneWidget);
      expect(find.text('17 dez'), findsOneWidget);
      expect(find.text('Fim do contrato'), findsOneWidget);
      expect(find.text('1º de fevereiro'), findsOneWidget);
      expect(find.text('17 de dezembro'), findsOneWidget);
    });

    testWidgets('warns in the last thirty days', (tester) async {
      await pumpContract(tester, DateTime(2026, 11, 16));
      expect(find.text('Em vigor'), findsOneWidget);

      await pumpContract(tester, DateTime(2026, 11, 17));
      expect(find.text('Faltam 30 dias'), findsOneWidget);

      await pumpContract(tester, DateTime(2026, 12, 16, 23));
      expect(find.text('Falta 1 dia'), findsOneWidget);

      await pumpContract(tester, DateTime(2026, 12, 17, 8));
      expect(find.text('Último dia'), findsOneWidget);
    });

    test('the line goes from the first to the last day', () {
      expect(contractTermProgress(contract, DateTime(2026)), 0);
      expect(contractTermProgress(contract, contract.startsOn), 0);
      expect(
        contractTermProgress(contract, DateTime(2026, 7, 10)),
        closeTo(0.5, 0.01),
      );
      expect(contractTermProgress(contract, contract.endsOn), 1);
      expect(contractTermProgress(contract, DateTime(2027)), 1);
    });
  });
}
