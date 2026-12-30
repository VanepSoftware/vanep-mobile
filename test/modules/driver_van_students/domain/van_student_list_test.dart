import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/legs_summary.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/family_status.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_filter.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_list.dart';

import '../driver_van_students_fixtures.dart';

const noFilter = VanStudentFilter();

void main() {
  test('the other leg counts only when it is on the same day', () {
    final splitWeek = studentFixture(
      slots: const [mondayMorningOutbound, tuesdayAfternoonReturn],
    );

    expect(otherLegShifts(uninvitedLaura, OperationShift.morning), {
      OperationShift.afternoon,
    });
    expect(otherLegShifts(splitWeek, OperationShift.morning), {null});
    expect(otherLegShifts(afternoonMiguel, OperationShift.afternoon), {null});
  });

  group('groupByShift', () {
    test('a student is in every shift it rides, in the shift order', () {
      final groups = groupByShift([afternoonMiguel, uninvitedLaura], noFilter);

      expect(groups, [
        VanStudentShiftGroup(
          shift: OperationShift.morning,
          students: [uninvitedLaura],
        ),
        VanStudentShiftGroup(
          shift: OperationShift.afternoon,
          students: [afternoonMiguel, uninvitedLaura],
        ),
      ]);
      expect(
        legsInShift(uninvitedLaura, OperationShift.morning),
        LegsSummary.outboundOnly,
      );
      expect(
        legsInShift(uninvitedLaura, OperationShift.afternoon),
        LegsSummary.homeboundOnly,
      );
    });

    test('only the filtered shifts are shown', () {
      final groups = groupByShift([
        uninvitedLaura,
      ], const VanStudentFilter(shifts: {OperationShift.afternoon}));

      expect(groups.single.shift, OperationShift.afternoon);
    });

    test('a student without a schedule is in a group of its own, last', () {
      final unscheduled = studentFixture(token: 'student-ana', slots: const []);

      final groups = groupByShift([unscheduled, afternoonMiguel], noFilter);

      expect(groups.last.shift, isNull);
      expect(groups.last.students, [unscheduled]);
    });
  });

  group('matchesStudentFilter', () {
    test('without options every student matches', () {
      final unscheduled = studentFixture(slots: const []);

      expect(matchesStudentFilter(unscheduled, noFilter), isTrue);
    });

    test('shift and school add up', () {
      const morningOfHorizonte = VanStudentFilter(
        shifts: {OperationShift.morning},
        schools: {'Col. Horizonte'},
      );

      expect(matchesStudentFilter(uninvitedLaura, morningOfHorizonte), isTrue);
      expect(
        matchesStudentFilter(afternoonMiguel, morningOfHorizonte),
        isFalse,
      );
      expect(
        matchesStudentFilter(
          uninvitedLaura,
          const VanStudentFilter(schools: {'Esc. Pequeno Príncipe'}),
        ),
        isFalse,
      );
    });
  });

  test('a filter option that is gone is dropped', () {
    const filter = VanStudentFilter(
      shifts: {OperationShift.morning, OperationShift.night},
      schools: {'Col. Horizonte', 'Antiga'},
    );

    expect(
      filter.keepOnly(
        shifts: [OperationShift.morning],
        schools: ['Col. Horizonte'],
      ),
      const VanStudentFilter(
        shifts: {OperationShift.morning},
        schools: {'Col. Horizonte'},
      ),
    );
  });

  test('toggling turns an option on and off', () {
    final on = noFilter
        .toggleShift(OperationShift.morning)
        .toggleSchool('Col. Horizonte');

    expect(on.count, 2);
    expect(
      on.toggleShift(OperationShift.morning).toggleSchool('Col. Horizonte'),
      noFilter,
    );
  });

  test('the search ignores case and accents', () {
    final sofia = studentFixture(name: 'Sofía Lima');

    expect(searchVanStudents([sofia, uninvitedLaura], ' SOFIA '), [sofia]);
  });

  test('the pending students are split by the match of the family', () {
    final joinedWithoutMatch = studentFixture(
      token: 'student-ana',
      familyStatus: FamilyStatus.familyJoined,
    );

    final pending = pendingStudents([...vanStudents, joinedWithoutMatch]);
    final (toConfirm, outside) = splitByMatch(pending);

    expect(pending, isNot(contains(contractedBruno)));
    expect(toConfirm, [joinedRafael]);
    expect(outside, [
      uninvitedLaura,
      invitedSofia,
      afternoonMiguel,
      joinedWithoutMatch,
    ]);
  });

  test('a student whose contract starts after today is about to start', () {
    final today = DateTime(2026, 12, 20, 18);
    final pedro = studentFixture(
      token: 'item-pedro',
      name: 'Pedro Oliveira',
      startsOn: DateTime(2027, 2),
    );
    final startsToday = studentFixture(
      token: 'item-ana',
      startsOn: DateTime(2026, 12, 20),
    );

    final (upcoming, onRoute) = splitByStart([
      pedro,
      startsToday,
      contractedBruno,
    ], today);

    expect(upcoming, [pedro]);
    expect(onRoute, [startsToday, contractedBruno]);
  });
}
