import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_central_menus.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

import '../driver_van_central_fixtures.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    TestDriverAttendance attendance, {
    List<DriverVan> vans = const [],
    DriverOccupancy? occupancy,
    Map<String, DriverOccupancy> vanOccupancies = const {},
  }) async {
    tester.view.physicalSize = const Size(1200, 3200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: VanepTheme.light(),
        locale: const Locale('pt'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: VanCentralMenus(
              state: VanCentralState(
                status: VanCentralStatus.loaded,
                attendance: attendance,
                vans: vans,
                occupancy: occupancy,
                vanOccupancies: vanOccupancies,
              ),
              actions: VanCentralActions(
                onRegisterVan: () {},
                onOpenVanDetails: () {},
                onOpenServiceAreas: () {},
                onOpenStudents: () {},
                onOpenVanDocuments: () {},
                onOpenAssistants: () {},
                onOpenComingSoon: (_) {},
                onAcceptingStudentsChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('with several vans the students entry counts the selected van', (
    tester,
  ) async {
    await pump(
      tester,
      testAttendance,
      vans: const [firstVan, secondVan],
      occupancy: testOccupancy,
      vanOccupancies: const {'van-1': testNightOccupancy},
    );

    expect(find.textContaining('8 alunos'), findsOneWidget);
    expect(find.textContaining('28 alunos'), findsNothing);
  });

  testWidgets(
    'the service section is the general one with any number of vans',
    (tester) async {
      await pump(tester, testAttendance, vans: const [firstVan]);
      expect(find.text('Atendimento geral'), findsOneWidget);

      await pump(tester, testAttendance, vans: const [firstVan, secondVan]);
      expect(find.text('Atendimento geral'), findsOneWidget);
    },
  );

  testWidgets('an approved driver sees the new students switch', (
    tester,
  ) async {
    await pump(tester, testAttendance);

    expect(find.byType(Switch), findsOneWidget);
  });

  testWidgets('a driver under review does not see the switch', (tester) async {
    await pump(
      tester,
      const TestDriverAttendance(acceptingStudents: false, approved: false),
    );

    expect(find.byType(Switch), findsNothing);
  });
}
