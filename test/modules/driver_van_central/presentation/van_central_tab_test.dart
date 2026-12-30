import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_central_tab.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_selected_card.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_switch_sheet.dart';

import '../../../core/ui/localized_harness.dart';
import '../driver_van_central_fixtures.dart';
import '../driver_van_central_mocks.dart';

final twoVans = VanCentralState(
  status: VanCentralStatus.loaded,
  vans: const [firstVan, secondVan],
  selectedVanToken: 'van-1',
  occupancy: testOccupancy,
  vanOccupancies: const {'van-1': testOccupancy, 'van-2': testNightOccupancy},
  assistants: testAssistants,
  compliance: testVansCompliance,
  attendance: testAttendance,
);

void main() {
  late MockVanCentralCubit cubit;
  late int registrations;
  late int openedAreas;

  setUp(() {
    cubit = MockVanCentralCubit();
    registrations = 0;
    openedAreas = 0;
    when(() => cubit.refresh()).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester,
    VanCentralState state, {
    Stream<VanCentralState> states = const Stream.empty(),
  }) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(cubit, states, initialState: state);
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<VanCentralCubit>.value(
          value: cubit,
          child: Scaffold(
            body: VanCentralTab(
              onRegisterVan: () async => registrations++,
              onOpenVanDetails: () async {},
              onOpenServiceAreas: () async => openedAreas++,
              onOpenStudents: (_) async {},
              onOpenVanDocuments: (_) async {},
              onOpenComingSoon: (_) async {},
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the selected van, its shifts and the menu details', (
    tester,
  ) async {
    await pump(tester, twoVans);

    expect(find.text('Sprinter 415'), findsOneWidget);
    expect(find.text('SDF4E21'), findsOneWidget);
    expect(find.text('Lotada'), findsOneWidget);
    expect(find.text('4 vagas'), findsOneWidget);
    expect(find.text('Noite'), findsNothing);
    expect(find.text('28'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Vence em 12 dias'), findsOneWidget);
  });

  testWidgets('new students and service areas are separate rows', (
    tester,
  ) async {
    when(() => cubit.setAcceptingStudents(any())).thenAnswer((_) async {});
    await pump(tester, twoVans);

    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.byType(Switch));
    await tester.tap(find.text('Aceitar novos alunos'));
    verify(() => cubit.setAcceptingStudents(false)).called(2);
    expect(openedAreas, 0);

    await tester.ensureVisible(find.text('Áreas de atendimento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Áreas de atendimento'));
    expect(openedAreas, 1);
  });

  testWidgets('the switch waits while the change is running', (tester) async {
    await pump(tester, twoVans.copyWith(isChangingAttendance: true));

    await tester.tap(find.text('Aceitar novos alunos'));

    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
    verifyNever(() => cubit.setAcceptingStudents(any()));
  });

  testWidgets('before the approval only the service areas are offered', (
    tester,
  ) async {
    await pump(
      tester,
      twoVans.copyWith(
        attendance: const TestDriverAttendance(
          acceptingStudents: false,
          approved: false,
        ),
      ),
    );

    expect(find.byType(Switch), findsNothing);
    expect(find.text('Áreas de atendimento'), findsOneWidget);
  });

  testWidgets('says so when the change fails', (tester) async {
    await pump(
      tester,
      twoVans,
      states: Stream.value(twoVans.copyWith(attendanceChangeFailed: true)),
    );
    await tester.pump();

    expect(
      find.text(
        'Não foi possível mudar o aceite de novos alunos. Tente de novo.',
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('without the side data the entries stay, without details', (
    tester,
  ) async {
    await pump(
      tester,
      const VanCentralState(status: VanCentralStatus.loaded, vans: [firstVan]),
    );

    expect(
      find.text('Não foi possível carregar a ocupação agora.'),
      findsOneWidget,
    );
    expect(find.text('Alunos'), findsOneWidget);
    expect(find.text('Documentos'), findsOneWidget);
    expect(find.text('0'), findsNothing);
  });

  testWidgets('a single van has nothing to switch to', (tester) async {
    await pump(
      tester,
      const VanCentralState(
        status: VanCentralStatus.loaded,
        vans: [firstVan],
        occupancy: testOccupancy,
      ),
    );

    expect(find.byType(VanSwitchIcon), findsNothing);
    await tester.tap(find.text('Sprinter 415'));
    await tester.pumpAndSettle();
    expect(find.byType(VanSwitchSheet), findsNothing);
  });

  testWidgets('a van out of operation says so', (tester) async {
    await pump(tester, twoVans.copyWith(selectedVanToken: 'van-2'));

    expect(find.text('RTA3B45 · Fora de operação'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Trocar de van.*Fora de operação')),
      findsOneWidget,
    );
  });

  testWidgets('tapping the card lists the vans and selects another one', (
    tester,
  ) async {
    await pump(tester, twoVans);

    await tester.tap(find.byType(VanSwitchIcon));
    await tester.pumpAndSettle();
    expect(find.text('Suas vans'), findsOneWidget);
    await tester.tap(find.text('Master'));
    await tester.pumpAndSettle();

    verify(() => cubit.selectVan('van-2')).called(1);
    expect(find.byType(VanSwitchSheet), findsNothing);
  });

  testWidgets('closing the sheet keeps the van', (tester) async {
    await pump(tester, twoVans);

    await tester.tap(find.byType(VanSwitchIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    verifyNever(() => cubit.selectVan(any()));
    expect(registrations, 0);
  });

  testWidgets('registers another van from the header and from the sheet', (
    tester,
  ) async {
    await pump(tester, twoVans);

    await tester.tap(find.byTooltip('Cadastrar outra van'));
    await tester.pumpAndSettle();
    expect(registrations, 1);

    await tester.tap(find.byType(VanSwitchIcon));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cadastrar outra van'));
    await tester.pumpAndSettle();
    expect(registrations, 2);
  });

  testWidgets('without a van it invites to register the first one', (
    tester,
  ) async {
    await pump(tester, const VanCentralState(status: VanCentralStatus.loaded));

    expect(find.text('Cadastre sua van'), findsOneWidget);
    expect(find.text('Áreas de atendimento'), findsOneWidget);
    expect(find.byTooltip('Cadastrar outra van'), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await pump(tester, twoVans);
    tester.view.physicalSize = const Size(320, 1000);
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final label in ['Manhã', 'Tarde', 'Alunos']) {
      final text = find.text(label);
      expect(
        tester.getSize(text).width,
        greaterThanOrEqualTo(
          tester.renderObject<RenderBox>(text).getMinIntrinsicWidth(1000),
        ),
        reason: label,
      );
    }
  });
}
