import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/domain/usecases/driver_home_rules.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_companion_sections.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_main_card.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_onboarding_cards.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_shortcuts.dart';

import '../driver_home_fixture.dart';

class FakeDriverHomeNavigation implements DriverHomeNavigation {
  final List<Shortcut> shortcutsOpened = [];
  int regularizations = 0;
  final List<RegistrationStep> stepsOpened = [];
  final List<String> checklists = [];
  final List<String> calls = [];

  @override
  void openShortcut(Shortcut shortcut) => shortcutsOpened.add(shortcut);

  @override
  void openRegularization() => regularizations++;

  @override
  void openRegistrationStep(
    RegistrationStep step,
    RegistrationProgress progress,
  ) => stepsOpened.add(step);

  @override
  void openChecklist(String tripId) => checklists.add(tripId);

  @override
  void callContact(String tripId) => calls.add(tripId);
}

const phaseTitles = {
  HomePhase.blocked: 'Novas propostas estão pausadas',
  HomePhase.incomplete: 'Complete seu cadastro',
  HomePhase.underReview: 'A Vanep está conferindo seus documentos',
  HomePhase.rejected: 'Cadastro rejeitado',
  HomePhase.inProgress: 'EM ROTA · MANHÃ',
  HomePhase.beforeDeparture: 'Antes de sair',
  HomePhase.shiftCompleted: 'Turno concluído',
  HomePhase.buildingRoute: 'Traga os alunos que você já tem',
  HomePhase.noRouteToday: 'Sem rota hoje',
};

void main() {
  for (final phase in HomePhase.values) {
    testWidgets('DriverHomeMainCard renders $phase and companion sections', (
      tester,
    ) async {
      final data = driverHomeFixture(phase);
      final navigation = FakeDriverHomeNavigation();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Scaffold(
            body: ListView(
              children: [
                DriverHomeMainCard(
                  data: data,
                  phase: phase,
                  navigation: navigation,
                  enabled: true,
                  onStartRoute: () {},
                  onConfirmStop: (_) async {},
                ),
                DriverHomeCompanionSections(
                  phase: phase,
                  data: data,
                  rules: const DriverHomeRules(),
                  navigation: navigation,
                ),
              ],
            ),
          ),
        ),
      );
      expect(find.text(phaseTitles[phase]!), findsWidgets);
      final card = tester.widget<VanepCard>(find.byType(VanepCard));
      expect(card.isError, phase == HomePhase.rejected);
    });
  }

  testWidgets('shortcuts in the same row share height and icon position', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: Scaffold(
          body: ListView(
            children: [
              DriverHomeShortcuts(
                data: driverHomeFixture(HomePhase.buildingRoute),
                rules: const DriverHomeRules(),
                onOpen: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    final tiles = find.byType(DriverShortcutTileButton);
    final rects = [for (var i = 0; i < 6; i++) tester.getRect(tiles.at(i))];
    final icons = find.descendant(of: tiles, matching: find.byType(Icon));
    final iconTops = [
      for (var i = 0; i < 6; i++) tester.getRect(icons.at(i)).top,
    ];
    expect(iconTops.sublist(0, 3).toSet(), hasLength(1));
    expect(iconTops.sublist(3).toSet(), hasLength(1));
    for (final row in [rects.sublist(0, 3), rects.sublist(3)]) {
      expect(row.map((rect) => rect.top).toSet(), hasLength(1));
      expect(row.map((rect) => rect.height).toSet(), hasLength(1));
      expect(row.map((rect) => rect.width.round()).toSet(), hasLength(1));
    }
  });

  testWidgets(
    'incomplete state keeps six shortcuts with only Documents enabled',
    (tester) async {
      final opened = <Shortcut>[];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('pt'),
          home: Scaffold(
            body: DriverHomeShortcuts(
              data: const DriverHomeData(
                registration: RegistrationStatus.incomplete,
              ),
              rules: const DriverHomeRules(),
              onOpen: opened.add,
            ),
          ),
        ),
      );
      final buttons = tester
          .widgetList<OutlinedButton>(find.byType(OutlinedButton))
          .toList();
      expect(buttons.length, 6);
      expect(
        buttons.take(5).every((button) => button.onPressed == null),
        isTrue,
      );
      expect(buttons.last.onPressed, isNotNull);
      await tester.tap(find.text('Documentos'));
      await tester.pumpAndSettle();
      expect(opened, [Shortcut.documents]);
    },
  );

  Future<void> pumpHome(
    WidgetTester tester,
    HomePhase phase,
    DriverHomeData data,
  ) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: Scaffold(
        body: ListView(
          children: [
            DriverHomeMainCard(
              data: data,
              phase: phase,
              navigation: FakeDriverHomeNavigation(),
              enabled: true,
              onStartRoute: () {},
              onConfirmStop: (_) async {},
            ),
            DriverHomeCompanionSections(
              phase: phase,
              data: data,
              rules: const DriverHomeRules(),
              navigation: FakeDriverHomeNavigation(),
            ),
          ],
        ),
      ),
    ),
  );

  for (final count in [0, 7, 23]) {
    testWidgets('before departure shows the real student count ($count)', (
      tester,
    ) async {
      const trip = Trip(
        id: 'trip',
        status: TripStatus.notStarted,
        label: 'AFTERNOON',
      );
      await pumpHome(
        tester,
        HomePhase.beforeDeparture,
        DriverHomeData(
          registration: RegistrationStatus.approved,
          todayTrip: trip,
          studentCount: count,
        ),
      );
      expect(find.text('$count'), findsOneWidget);
      expect(find.text('ROTA · TARDE'), findsOneWidget);
      for (final invented in ['14', '10', '2', 'Saída 6h20', 'Marcos na van']) {
        if (invented == '$count') continue;
        expect(find.text(invented), findsNothing);
      }
    });
  }

  testWidgets('in progress renders the next stop only when the API sends it', (
    tester,
  ) async {
    const trip = Trip(
      id: 'trip',
      status: TripStatus.inProgress,
      label: 'MORNING',
    );
    await pumpHome(
      tester,
      HomePhase.inProgress,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        todayTrip: trip,
      ),
    );
    expect(find.text('PRÓXIMA PARADA'), findsNothing);
    expect(find.text('Beatriz e Gabriel'), findsNothing);
    expect(find.textContaining('a bordo'), findsNothing);

    await pumpHome(
      tester,
      HomePhase.inProgress,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        todayTrip: trip,
        nextConfirmation: StopConfirmation(
          tripId: 'trip',
          stopId: 'stop-9',
          studentId: 'student-9',
          studentName: 'Joana Prado',
          action: StopAction.disembarking,
        ),
      ),
    );
    expect(find.text('PRÓXIMA PARADA'), findsOneWidget);
    expect(find.text('Joana Prado'), findsOneWidget);
    expect(find.text('Deslize para confirmar desembarque'), findsOneWidget);
  });

  testWidgets(
    'shift completed shows the real next shift and no invented KPIs',
    (tester) async {
      await pumpHome(
        tester,
        HomePhase.shiftCompleted,
        const DriverHomeData(
          registration: RegistrationStatus.approved,
          todayTrip: Trip(
            id: 'trip',
            status: TripStatus.completed,
            label: 'AFTERNOON',
          ),
          laterShiftLabel: 'NIGHT',
        ),
      );
      expect(find.text('TARDE'), findsOneWidget);
      expect(find.text('Próximo turno: Noite'), findsOneWidget);
      expect(find.text('1h03'), findsNothing);
      expect(find.text('13 alunos entregues'), findsNothing);
    },
  );

  testWidgets('blocked card follows the block reason from the API', (
    tester,
  ) async {
    await pumpHome(
      tester,
      HomePhase.blocked,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        expiredDocument: true,
      ),
    );
    expect(find.text('Atualize os documentos vencidos.'), findsOneWidget);
    expect(find.text('Documento vencido'), findsOneWidget);
    expect(find.text('Ver fatura'), findsNothing);
    expect(find.textContaining(r'R$'), findsNothing);

    await pumpHome(
      tester,
      HomePhase.blocked,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        subscriptionBlocked: true,
      ),
    );
    expect(find.text('Regularize sua assinatura Vanep.'), findsOneWidget);
    expect(find.text('Ver fatura'), findsOneWidget);
    expect(find.text('Documento vencido'), findsNothing);
  });

  testWidgets('no route today hides the family counter when it is unknown', (
    tester,
  ) async {
    await pumpHome(
      tester,
      HomePhase.noRouteToday,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        studentCount: 5,
      ),
    );
    expect(find.text('Sem rota hoje'), findsOneWidget);
    expect(find.textContaining('com família no app'), findsNothing);

    await pumpHome(
      tester,
      HomePhase.noRouteToday,
      const DriverHomeData(
        registration: RegistrationStatus.approved,
        studentCount: 5,
        familiesInApp: 2,
      ),
    );
    expect(find.text('2 de 5 com família no app'), findsOneWidget);
  });

  Future<void> pumpCard(WidgetTester tester, Widget card) => tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('pt'),
      home: Scaffold(body: SingleChildScrollView(child: card)),
    ),
  );

  const steps = ['Seus dados', 'Sua van', 'Documentos', 'Áreas de atendimento'];

  testWidgets('the registration card numbers the four steps in order', (
    tester,
  ) async {
    await pumpCard(
      tester,
      DriverIncompleteCard(
        progress: const RegistrationProgress(
          personalDataGaps: [PersonalDataGap.address],
        ),
        navigation: FakeDriverHomeNavigation(),
      ),
    );

    for (final (index, step) in steps.indexed) {
      expect(find.text(step), findsOneWidget);
      expect(find.text('${index + 1}'), findsOneWidget);
    }
    expect(
      [for (final step in steps) tester.getTopLeft(find.text(step)).dy],
      orderedEquals(
        [for (final step in steps) tester.getTopLeft(find.text(step)).dy]
          ..sort(),
      ),
    );
    expect(find.text('CADASTRO · 0 DE 4'), findsOneWidget);
    expect(find.text('Agora'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('^Seus dados, etapa atual')),
      findsOneWidget,
    );
    expect(find.text('Falta seu endereço'), findsOneWidget);
    expect(
      find.text('Depois do envio, a análise leva até 2 dias úteis.'),
      findsNothing,
    );
  });

  testWidgets('done steps get a check and the first pending one is current', (
    tester,
  ) async {
    final navigation = FakeDriverHomeNavigation();
    await pumpCard(
      tester,
      DriverIncompleteCard(
        progress: const RegistrationProgress(
          hasVan: true,
          pendingDocumentCount: 2,
        ),
        navigation: navigation,
      ),
    );

    expect(find.byIcon(Icons.check), findsNWidgets(2));
    expect(find.text('1'), findsNothing);
    expect(find.text('2'), findsNothing);
    expect(find.text('CADASTRO · 2 DE 4'), findsOneWidget);
    expect(
      find.text('CNH, seus documentos e os da van · 2 pendentes'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Seus dados, concluída'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.tap(find.text('Seus dados'));
    await tester.tap(find.text('Áreas de atendimento'));

    expect(navigation.stepsOpened, [
      RegistrationStep.documents,
      RegistrationStep.personalData,
      RegistrationStep.serviceAreas,
    ]);
  });

  for (final (gap, hint) in [
    (DriverLicenseGap.rejected, 'CNH reprovada, envie de novo'),
    (DriverLicenseGap.expired, 'CNH vencida, envie a nova'),
    (
      DriverLicenseGap.category,
      'A categoria da CNH não serve para transporte escolar',
    ),
  ]) {
    testWidgets('the documents step explains a $gap license', (tester) async {
      await pumpCard(
        tester,
        DriverIncompleteCard(
          progress: RegistrationProgress(
            hasVan: true,
            documentsSent: true,
            licenseGap: gap,
            pendingDocumentCount: 1,
          ),
          navigation: FakeDriverHomeNavigation(),
        ),
      );

      expect(find.text(hint), findsOneWidget);
    });
  }

  testWidgets('with every step done the button sends for review', (
    tester,
  ) async {
    var submissions = 0;
    final navigation = FakeDriverHomeNavigation();
    await pumpCard(
      tester,
      DriverIncompleteCard(
        progress: const RegistrationProgress(
          hasVan: true,
          documentsSent: true,
          hasServiceArea: true,
        ),
        navigation: navigation,
        onSubmit: () => submissions++,
      ),
    );

    expect(find.text('Continuar'), findsNothing);
    expect(find.text('Agora'), findsNothing);
    expect(find.text('CADASTRO · 4 DE 4'), findsOneWidget);

    await tester.tap(find.text('Enviar para análise'));

    expect(submissions, 1);
    expect(navigation.stepsOpened, isEmpty);
  });

  testWidgets(
    'sending waits for the service areas, which the back does not require',
    (tester) async {
      await pumpCard(
        tester,
        DriverIncompleteCard(
          progress: const RegistrationProgress(
            hasVan: true,
            documentsSent: true,
          ),
          navigation: FakeDriverHomeNavigation(),
          onSubmit: () {},
        ),
      );

      expect(find.text('Enviar para análise'), findsNothing);
      expect(find.text('Bairros e escolas que você atende'), findsOneWidget);
    },
  );

  testWidgets('the review card shows when the registration was sent', (
    tester,
  ) async {
    await pumpCard(
      tester,
      DriverUnderReviewCard(submittedAt: DateTime(2026, 11, 29, 14, 30)),
    );

    expect(find.text('Enviado em 29/11'), findsOneWidget);
    expect(find.text('Agora'), findsNothing);
    expect(find.text('Ver o que foi enviado'), findsNothing);
    expect(find.bySemanticsLabel('Em análise, etapa atual'), findsOneWidget);
    expect(find.byType(DriverTimelineRow), findsNWidgets(3));
  });

  testWidgets('a rejection with something to fix opens that step', (
    tester,
  ) async {
    final navigation = FakeDriverHomeNavigation();
    await pumpCard(
      tester,
      DriverRejectedCard(
        data: const DriverHomeData(
          registration: RegistrationStatus.rejected,
          progress: RegistrationProgress(
            hasVan: true,
            licenseGap: DriverLicenseGap.rejected,
            hasServiceArea: true,
          ),
        ),
        navigation: navigation,
        onSubmit: () => fail('nothing to send yet'),
      ),
    );

    await tester.tap(find.text('Corrigir e reenviar'));

    expect(navigation.stepsOpened, [RegistrationStep.documents]);
  });

  testWidgets('a rejection with nothing left to fix sends again', (
    tester,
  ) async {
    var submissions = 0;
    await pumpCard(
      tester,
      DriverRejectedCard(
        data: const DriverHomeData(
          registration: RegistrationStatus.rejected,
          progress: RegistrationProgress(
            hasVan: true,
            documentsSent: true,
            hasServiceArea: true,
          ),
        ),
        navigation: FakeDriverHomeNavigation(),
        onSubmit: () => submissions++,
      ),
    );

    await tester.tap(find.text('Reenviar para análise'));

    expect(submissions, 1);
  });
}
