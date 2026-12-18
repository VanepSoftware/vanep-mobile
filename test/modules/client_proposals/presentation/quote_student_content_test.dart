import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/quote_request_setup.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/quote_student_content.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';

import '../client_proposals_fixtures.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  final student = QuoteStudent(dependent: testBia, week: testBiaWeek);

  test('the days come from the school week and the legs from the draft', () {
    final item = const RequestDraftItem(
      dependentToken: 'dep-bia',
      legsByDay: {
        Weekday.monday: {RouteLeg.outbound, RouteLeg.homebound},
        Weekday.tuesday: {RouteLeg.outbound},
      },
    );

    final days = quoteStudentDays(l10n, student, item);

    expect(days.map((day) => day.weekday), weekdaysMondayToFriday);
    expect(days.first.shiftLabel, 'Tarde');
    expect(days[1].hasOutbound, isTrue);
    expect(days[1].hasHomebound, isFalse);
    expect(days[2].hasOutbound, isFalse);
  });

  test('the detail has the full name, the school and the full pickup', () {
    final content = quoteStudentContent(l10n, student, null);

    expect(content.name, 'Bia Souza');
    expect(content.ageLabel, isNull);
    expect(content.school?.title, 'Colégio Delta');
    expect(content.pickup, isNotNull);
    expect(content.daysNote, 'Turnos do cadastro');
  });
}
