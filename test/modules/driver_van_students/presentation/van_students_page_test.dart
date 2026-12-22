import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/family_status.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_filter.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_state.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_students_page.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_filter_sheet.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_match_sheet.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_student_row.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/widgets/van_students_all_tab.dart';

import '../../../core/ui/localized_harness.dart';
import '../driver_van_students_fixtures.dart';
import '../driver_van_students_mocks.dart';

final loadedState = VanStudentsState(
  status: VanStudentsStatus.loaded,
  students: vanStudents,
);

final pendingState = loadedState.copyWith(tab: VanStudentsTab.pending);

void main() {
  late MockVanStudentsCubit cubit;
  late MockTextSharer sharer;
  String? addedStudent;
  late List<DriverStudent> openedStudents;

  setUpAll(() {
    registerFallbackValue(uninvitedLaura);
    registerFallbackValue(const VanStudentFilter());
  });

  setUp(() {
    cubit = MockVanStudentsCubit();
    sharer = MockTextSharer();
    addedStudent = null;
    openedStudents = [];
    when(() => sharer.shareText(any())).thenAnswer((_) async {});
    when(() => cubit.isClosed).thenReturn(false);
    when(() => cubit.refresh()).thenAnswer((_) async {});
    when(() => cubit.inviteFamily(any())).thenAnswer((_) async {});
    when(() => cubit.mergeFamily(any())).thenAnswer((_) async {});
    when(() => cubit.dismissFamilyMatch(any())).thenAnswer((_) async {});
    when(() => cubit.shareParentsGroupLink()).thenAnswer((_) async {});
  });

  Future<void> pumpPage(WidgetTester tester, VanStudentsState state) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    when(() => cubit.state).thenReturn(state);
    await tester.pumpWidget(
      localizedHarness(
        BlocProvider<VanStudentsCubit>.value(
          value: cubit,
          child: VanStudentsPage(
            vanCaption: 'Sprinter · SDF4E21',
            sharer: sharer,
            clock: () => DateTime(2026, 11, 8, 10),
            onAddStudent: () async => addedStudent,
            onOpenStudent: openedStudents.add,
          ),
        ),
      ),
    );
  }

  group('Todos', () {
    testWidgets('lists the students by shift, with their legs', (tester) async {
      await pumpPage(tester, loadedState);

      expect(find.text('Sprinter · SDF4E21'), findsOneWidget);
      expect(find.text('Manhã · 4'), findsOneWidget);
      expect(find.text('Tarde · 5'), findsOneWidget);
      expect(
        find.text('Col. Horizonte · ida, volta à tarde'),
        findsNWidgets(4),
      );
      expect(
        find.text('Col. Horizonte · volta, ida de manhã'),
        findsNWidgets(4),
      );
      expect(find.text('Col. Horizonte · só volta'), findsOneWidget);
      expect(find.text('Início em breve · 1'), findsNothing);
    });

    testWidgets('marks only the students without a family', (tester) async {
      await pumpPage(
        tester,
        VanStudentsState(
          status: VanStudentsStatus.loaded,
          students: [contractedBruno, afternoonMiguel],
        ),
      );

      expect(find.byType(VanStudentPendingMark), findsOneWidget);
    });

    testWidgets('tapping a student asks to open its detail', (tester) async {
      await pumpPage(tester, loadedState);

      await tester.tap(find.text('Bruno Costa').first);

      expect(openedStudents, [contractedBruno]);
    });

    testWidgets('the floating card leads to the pending students', (
      tester,
    ) async {
      await pumpPage(tester, loadedState);

      expect(find.text('4 Pendências'), findsOneWidget);
      await tester.tap(find.text('Ver'));

      verify(() => cubit.selectTab(VanStudentsTab.pending)).called(1);
    });

    testWidgets('the floating card leaves while searching or with nothing', (
      tester,
    ) async {
      await pumpPage(tester, loadedState.copyWith(isSearching: true));
      expect(find.byType(VanStudentsPendingCard), findsNothing);

      await pumpPage(
        tester,
        VanStudentsState(
          status: VanStudentsStatus.loaded,
          students: [contractedBruno],
        ),
      );
      expect(find.byType(VanStudentsPendingCard), findsNothing);
    });

    testWidgets('a student about to start comes first, out of the shifts', (
      tester,
    ) async {
      final pedro = studentFixture(
        token: 'item-pedro',
        name: 'Pedro Oliveira',
        familyStatus: FamilyStatus.withFamily,
        startsOn: DateTime(2027, 2),
      );
      await pumpPage(
        tester,
        VanStudentsState(
          status: VanStudentsStatus.loaded,
          students: [contractedBruno, pedro],
        ),
      );

      expect(find.text('Início em breve · 1'), findsOneWidget);
      expect(find.text('Col. Horizonte · Início 01/02'), findsOneWidget);
      expect(find.text('Manhã · 1'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Pedro Oliveira')).dy,
        lessThan(tester.getTopLeft(find.text('Manhã · 1')).dy),
      );
    });

    testWidgets('the filter applies only on confirmation', (tester) async {
      await pumpPage(tester, loadedState);

      await tester.tap(find.text('Filtrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarde'));
      await tester.pumpAndSettle();
      verifyNever(() => cubit.applyFilter(any()));
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();

      verify(
        () => cubit.applyFilter(
          const VanStudentFilter(shifts: {OperationShift.afternoon}),
        ),
      ).called(1);
    });

    testWidgets('closing the filter sheet changes nothing', (tester) async {
      await pumpPage(tester, loadedState);

      await tester.tap(find.text('Filtrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tarde'));
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.byType(VanStudentFilterSheet), findsNothing);
      verifyNever(() => cubit.applyFilter(any()));
    });

    testWidgets('Limpar turns every option off', (tester) async {
      await pumpPage(
        tester,
        loadedState.copyWith(
          filter: const VanStudentFilter(schools: {'Col. Horizonte'}),
        ),
      );

      await tester.tap(find.text('Filtrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Limpar'));
      await tester.pumpAndSettle();
      expect(find.text('Limpar'), findsNothing);
      await tester.tap(find.text('Aplicar'));
      await tester.pumpAndSettle();

      verify(() => cubit.applyFilter(const VanStudentFilter())).called(1);
    });

    testWidgets('without a result the filter stays reachable', (tester) async {
      await pumpPage(tester, loadedState.copyWith(query: 'ninguém'));

      expect(find.text('Nenhum aluno encontrado.'), findsOneWidget);
      expect(find.text('Filtrar'), findsOneWidget);
    });

    testWidgets('an empty van shows only the message', (tester) async {
      await pumpPage(
        tester,
        const VanStudentsState(status: VanStudentsStatus.loaded),
      );

      expect(find.text('Nenhum aluno por aqui ainda.'), findsOneWidget);
      expect(find.text('Filtrar'), findsNothing);
    });
  });

  group('Pendentes', () {
    testWidgets('splits the match from the families out of the app', (
      tester,
    ) async {
      await pumpPage(tester, pendingState);

      expect(find.text('Confirmar cadastro'), findsOneWidget);
      expect(find.text('É o mesmo aluno?'), findsOneWidget);
      expect(find.text('Família fora do app · 3'), findsOneWidget);
      expect(find.text('Col. Horizonte'), findsNWidgets(2));
      expect(find.text('Convite enviado há 2 dias'), findsOneWidget);
      expect(find.text('Convidar'), findsNWidgets(2));
      expect(find.text('Reenviar'), findsOneWidget);
    });

    testWidgets('counts the matches when there are several', (tester) async {
      await pumpPage(
        tester,
        pendingState.copyWith(
          students: [
            joinedRafael,
            studentFixture(
              token: 'student-caio',
              name: 'Caio Fernandes',
              familyStatus: FamilyStatus.familyJoined,
              familyMatch: rafaelMatch,
            ),
          ],
        ),
      );

      expect(find.text('Confirmar cadastro · 2'), findsOneWidget);
    });

    testWidgets('invites a family and shares the group link', (tester) async {
      await pumpPage(tester, pendingState);

      await tester.tap(find.text('Convidar').first);
      verify(() => cubit.inviteFamily(uninvitedLaura)).called(1);
      expect(openedStudents, isEmpty);

      await tester.tap(find.text('Enviar link'));
      verify(() => cubit.shareParentsGroupLink()).called(1);
    });

    testWidgets('the row being invited shows its progress', (tester) async {
      await pumpPage(
        tester,
        pendingState.copyWith(busyStudentToken: uninvitedLaura.token),
      );

      expect(find.text('Convidar'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('the sheet compares both records and merges', (tester) async {
      await pumpPage(tester, pendingState);

      await tester.tap(find.text('Ver'));
      await tester.pumpAndSettle();
      expect(find.text('Na sua lista'), findsOneWidget);
      expect(find.text('Col. Horizonte · Manhã'), findsOneWidget);
      expect(find.text('Rafael Costa, 9 anos'), findsOneWidget);
      expect(find.text('Responsável: Maria Costa'), findsOneWidget);
      await tester.tap(find.text('Sim, é o mesmo'));
      await tester.pumpAndSettle();

      verify(() => cubit.mergeFamily(joinedRafael)).called(1);
      verifyNever(() => cubit.dismissFamilyMatch(any()));
    });

    testWidgets('"Não é" dismisses the match', (tester) async {
      await pumpPage(tester, pendingState);

      await tester.tap(find.text('Ver'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Não é'));
      await tester.pumpAndSettle();

      verify(() => cubit.dismissFamilyMatch(joinedRafael)).called(1);
    });

    testWidgets('closing the sheet decides nothing', (tester) async {
      await pumpPage(tester, pendingState);

      await tester.tap(find.text('Ver'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();

      expect(find.byType(VanStudentMatchSheet), findsNothing);
      verifyNever(() => cubit.dismissFamilyMatch(any()));
      verifyNever(() => cubit.mergeFamily(any()));
    });

    testWidgets('with nothing pending the group link is still there', (
      tester,
    ) async {
      await pumpPage(
        tester,
        pendingState.copyWith(students: [contractedBruno]),
      );

      expect(find.text('Nenhuma pendência por aqui.'), findsOneWidget);
      await tester.tap(find.text('Enviar link'));
      verify(() => cubit.shareParentsGroupLink()).called(1);
    });

    testWidgets('with only matches to confirm the group link is still there', (
      tester,
    ) async {
      await pumpPage(tester, pendingState.copyWith(students: [joinedRafael]));

      expect(find.text('É o mesmo aluno?'), findsOneWidget);
      expect(find.text('Enviar link'), findsOneWidget);
    });

    testWidgets('a search without a result shows only the message', (
      tester,
    ) async {
      await pumpPage(
        tester,
        pendingState.copyWith(isSearching: true, query: 'ninguém'),
      );

      expect(find.text('Nenhum aluno encontrado.'), findsOneWidget);
      expect(find.text('Enviar link'), findsNothing);
    });

    testWidgets('the search also filters the pending ones', (tester) async {
      await pumpPage(tester, pendingState.copyWith(query: 'sofia'));

      expect(find.text('Sofia Lima'), findsOneWidget);
      expect(find.text('Laura Mendes'), findsNothing);
    });
  });

  testWidgets('a share request opens the share sheet with the invite text', (
    tester,
  ) async {
    whenListen(
      cubit,
      Stream.fromIterable([
        loadedState.copyWith(
          shareRequest: const VanStudentsShareRequest(
            inviteUrl: 'https://vanep.com.br/convite/X',
            studentName: 'Laura Mendes',
          ),
        ),
      ]),
      initialState: loadedState,
    );
    when(() => cubit.clearShareRequest()).thenReturn(null);
    await pumpPage(tester, loadedState);
    await tester.pump();

    verify(
      () => sharer.shareText(
        'Oi! Sou o motorista da van de Laura Mendes. Baixe o Vanep para '
        'receber os avisos do transporte: https://vanep.com.br/convite/X',
      ),
    ).called(1);
    verify(() => cubit.clearShareRequest()).called(1);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    when(() => cubit.load()).thenAnswer((_) async {});
    await pumpPage(
      tester,
      const VanStudentsState(status: VanStudentsStatus.loadFailed),
    );

    expect(find.text('Não foi possível carregar os alunos.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));
    verify(() => cubit.load()).called(1);
  });

  testWidgets('adding a student refreshes the list and confirms it', (
    tester,
  ) async {
    addedStudent = 'Laura Mendes';
    await pumpPage(tester, loadedState);

    await tester.tap(find.byTooltip('Adicionar aluno'));
    await tester.pump();

    verify(() => cubit.refresh()).called(1);
    expect(find.text('Laura Mendes foi cadastrado.'), findsOneWidget);
  });

  testWidgets('search replaces the header title, not the body', (tester) async {
    await pumpPage(tester, loadedState.copyWith(isSearching: true));
    expect(find.text('Alunos'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(TextField),
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'rafa');
    verify(() => cubit.changeQuery('rafa')).called(1);
    await tester.tap(find.byIcon(Icons.close));
    verify(() => cubit.closeSearch()).called(1);
  });

  for (final tab in VanStudentsTab.values) {
    testWidgets('${tab.name} fits a small phone with large text', (
      tester,
    ) async {
      await pumpPage(tester, loadedState.copyWith(tab: tab));
      tester.view.physicalSize = const Size(320, 1400);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
