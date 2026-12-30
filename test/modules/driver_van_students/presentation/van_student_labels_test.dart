import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/l10n/app_localizations_pt.dart';
import 'package:vanep_mobile/modules/driver_van_students/data/dtos/driver_student_dto.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/formatters/van_student_labels.dart';

import '../driver_van_students_fixtures.dart';

final l10n = AppLocalizationsPt();

final now = DateTime(2026, 11, 8, 10);

void main() {
  test('a family out of the app shows the school or the invite', () {
    expect(outsideStudentSubtitle(l10n, uninvitedLaura, now), 'Col. Horizonte');
    expect(
      outsideStudentSubtitle(l10n, invitedSofia, now),
      'Convite enviado há 2 dias',
    );
  });

  test('the shift row shows the legs, when there are any', () {
    final onlyOutbound = studentFixture(slots: const [mondayMorningOutbound]);

    expect(
      studentShiftSubtitle(l10n, onlyOutbound, OperationShift.morning),
      'Col. Horizonte · só ida',
    );
    expect(
      studentShiftSubtitle(l10n, afternoonMiguel, OperationShift.afternoon),
      'Col. Horizonte · só volta',
    );
    expect(
      studentShiftSubtitle(l10n, studentFixture(slots: const []), null),
      'Col. Horizonte',
    );
  });

  test('a day split between two shifts says when the other leg is', () {
    expect(
      studentShiftSubtitle(l10n, uninvitedLaura, OperationShift.morning),
      'Col. Horizonte · ida, volta à tarde',
    );
    expect(
      studentShiftSubtitle(l10n, uninvitedLaura, OperationShift.afternoon),
      'Col. Horizonte · volta, ida de manhã',
    );
  });

  test('a return that is not the same every day reads as varied days', () {
    final returnsOnMonday = studentFixture(
      slots: const [
        mondayMorningOutbound,
        mondayAfternoonReturn,
        ScheduleSlotDto(
          weekday: Weekday.tuesday,
          leg: RouteLeg.outbound,
          shift: OperationShift.morning,
          pickupTime: morningPickup,
        ),
      ],
    );

    expect(
      studentShiftSubtitle(l10n, returnsOnMonday, OperationShift.morning),
      'Col. Horizonte · ${l10n.negotiationLegsMixed}',
    );
  });

  test('the records of a match cope with a missing shift or age', () {
    const withoutAge = FamilyMatchDto(
      token: 'match-1',
      dependentToken: 'dep-rafael',
      dependentName: 'Rafael Costa',
      clientName: 'Maria Costa',
    );

    expect(studentSchoolAndShift(l10n, joinedRafael), 'Col. Horizonte · Manhã');
    expect(studentSchoolAndShift(l10n, contractedBruno), 'Col. Horizonte');
    expect(matchNameAndAge(l10n, rafaelMatch), 'Rafael Costa, 9 anos');
    expect(matchNameAndAge(l10n, withoutAge), 'Rafael Costa');
  });

  test('an invite sent today or yesterday reads naturally', () {
    expect(invitedAgoLabel(l10n, now, now), 'Convite enviado hoje');
    expect(
      invitedAgoLabel(l10n, now.subtract(const Duration(days: 1)), now),
      'Convite enviado há 1 dia',
    );
  });

  test('a refused action shows the API detail', () {
    expect(
      driverStudentFailureMessage(
        l10n,
        const DriverStudentRejectedFailure(
          detail: 'Este aluno já está ligado.',
        ),
      ),
      'Este aluno já está ligado.',
    );
    expect(
      driverStudentFailureMessage(l10n, const DriverStudentNetworkFailure()),
      'Sem conexão. Tente de novo.',
    );
  });
}
