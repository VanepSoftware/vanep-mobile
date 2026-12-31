import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/gender.dart';
import 'package:vanep_mobile/core/ui/vanep_gender_select.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/value_objects/dependent_draft.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_personal_data_page.dart';

import '../dependents_fixtures.dart';
import '../dependents_mocks.dart';
import 'dependents_page_harness.dart';

const pedro = TestDependent(
  token: 'dep-pedro',
  name: 'Pedro Oliveira',
  birthDate: '2015-03-22',
  gender: Gender.male,
  document: '52998224725',
);

void main() {
  late DependentEditorDoubles doubles;
  Dependent? result;

  setUpAll(registerDependentWidgetFallbacks);

  setUp(() {
    doubles = DependentEditorDoubles()..register();
    result = null;
  });

  tearDown(getIt.reset);

  Future<void> openEditor(
    WidgetTester tester, {
    TestDependent dependent = pedro,
  }) {
    return pumpAndOpen(
      tester,
      dependentsHarness(MockDependentsCubit(), (context) async {
        result = await openDependentPersonalData(context, dependent: dependent);
      }),
    );
  }

  VanepPrimaryButton saveButton(WidgetTester tester) {
    return tester.widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton));
  }

  testWidgets('shows the four fields filled with the dependent', (
    tester,
  ) async {
    await openEditor(tester);

    expect(find.text('Dados pessoais'), findsOneWidget);
    expect(find.text('Pedro'), findsOneWidget);
    expect(find.text('Nome'), findsOneWidget);
    expect(find.text('Data de nascimento'), findsOneWidget);
    expect(find.byType(VanepGenderSelect), findsOneWidget);
    expect(find.text('CPF'), findsOneWidget);
    expect(find.text('Pedro Oliveira'), findsOneWidget);
    expect(find.text('22/03/2015'), findsOneWidget);
    expect(find.text('529.982.247-25'), findsOneWidget);
  });

  testWidgets('the needed fields come apart from the optional ones', (
    tester,
  ) async {
    await openEditor(tester);

    Finder inSection(String title, String text) => find.descendant(
      of: find.widgetWithText(VanepSection, title),
      matching: find.text(text),
    );
    expect(inSection('Quem vai na van', 'Nome'), findsOneWidget);
    expect(inSection('Quem vai na van', '*'), findsOneWidget);
    expect(inSection('Quem vai na van', 'Data de nascimento'), findsOneWidget);
    expect(
      inSection('Quem vai na van', 'Necessária para pedir orçamento.'),
      findsOneWidget,
    );
    expect(inSection('Informações opcionais', 'Sexo'), findsOneWidget);
    expect(inSection('Informações opcionais', 'CPF'), findsOneWidget);
    expect(inSection('Informações opcionais', '*'), findsNothing);
  });

  testWidgets('an empty name shows what to type', (tester) async {
    await openEditor(tester);

    final nameField = tester.widget<TextField>(fieldLabeled('Nome'));

    expect(nameField.decoration!.hintText, 'Nome completo');
  });

  testWidgets('the keyboard starts each name with a capital letter', (
    tester,
  ) async {
    await openEditor(tester);

    expect(
      tester.widget<TextField>(fieldLabeled('Nome')).textCapitalization,
      TextCapitalization.words,
    );
  });

  group('the calendar of the birth date', () {
    DatePickerDialog openedCalendar(WidgetTester tester) =>
        tester.widget<DatePickerDialog>(find.byType(DatePickerDialog));

    testWidgets('starts on the years while there is no date', (tester) async {
      await openEditor(
        tester,
        dependent: const TestDependent(token: 'dep-davi', name: 'Davi'),
      );

      await tester.tap(find.byTooltip('Escolher no calendário'));
      await tester.pumpAndSettle();

      expect(openedCalendar(tester).initialCalendarMode, DatePickerMode.year);
    });

    testWidgets('starts on the years while the date is incomplete', (
      tester,
    ) async {
      await openEditor(tester);

      await tester.enterText(fieldLabeled('Data de nascimento'), '2203');
      await tester.tap(find.byTooltip('Escolher no calendário'));
      await tester.pumpAndSettle();

      expect(openedCalendar(tester).initialCalendarMode, DatePickerMode.year);
    });

    testWidgets('starts on the day already informed', (tester) async {
      await openEditor(tester);

      await tester.tap(find.byTooltip('Escolher no calendário'));
      await tester.pumpAndSettle();

      final calendar = openedCalendar(tester);
      expect(calendar.initialCalendarMode, DatePickerMode.day);
      expect(calendar.initialDate, DateTime(2015, 3, 22));
    });
  });

  testWidgets('saving is disabled while nothing changed', (tester) async {
    await openEditor(tester);

    expect(saveButton(tester).onPressed, isNull);

    await tester.enterText(fieldLabeled('Nome'), 'Pedro O. Lima');
    await tester.pump();

    expect(saveButton(tester).onPressed, isNotNull);
  });

  testWidgets('the CPF and the birth date are masked while typed', (
    tester,
  ) async {
    await openEditor(tester);

    await tester.enterText(fieldLabeled('CPF'), '39053344705');
    await tester.enterText(fieldLabeled('Data de nascimento'), '01022016');
    await tester.pump();

    expect(find.text('390.533.447-05'), findsOneWidget);
    expect(find.text('01/02/2016'), findsOneWidget);
  });

  testWidgets('an invalid CPF shows its message and sends nothing', (
    tester,
  ) async {
    await openEditor(tester);

    await tester.enterText(fieldLabeled('CPF'), '11111111111');
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.pump();

    expect(
      find.text('CPF inválido. Verifique os números informados.'),
      findsOneWidget,
    );
    verifyNever(
      () => doubles.updateDependent(
        snapshot: any(named: 'snapshot'),
        draft: any(named: 'draft'),
      ),
    );
  });

  testWidgets('leaving a blank name shows the required message', (
    tester,
  ) async {
    await openEditor(tester);

    await tester.enterText(fieldLabeled('Nome'), '');
    await tester.tap(fieldLabeled('CPF'));
    await tester.pump();

    expect(find.text('Informe o nome do dependente.'), findsOneWidget);
  });

  testWidgets('saving hands back the saved dependent', (tester) async {
    doubles.updateReturns(pedro);
    await openEditor(tester);

    await tester.enterText(fieldLabeled('Data de nascimento'), '01022016');
    await tester.pump();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    final draft =
        verify(
              () => doubles.updateDependent(
                snapshot: pedro,
                draft: captureAny(named: 'draft'),
              ),
            ).captured.single
            as DependentDraft;
    expect(draft.birthDate, '2016-02-01');
    expect(result, pedro);
    expect(find.byType(DependentPersonalDataPage), findsNothing);
  });
}
