import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/core/domain/schedule/legs_summary.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/formatters/search_text.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/family_status.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/value_objects/van_student_filter.dart';

class VanStudentShiftGroup extends Equatable {
  const VanStudentShiftGroup({required this.shift, required this.students});

  final OperationShift? shift;
  final List<DriverStudent> students;

  @override
  List<Object?> get props => [shift, students];
}

Set<OperationShift> shiftsOfStudent(DriverStudent student) {
  return {for (final slot in student.slots) slot.shift};
}

List<OperationShift> shiftsInUse(List<DriverStudent> students) {
  final used = {for (final student in students) ...shiftsOfStudent(student)};
  return [
    for (final shift in OperationShift.values)
      if (used.contains(shift)) shift,
  ];
}

List<String> schoolsInUse(List<DriverStudent> students) {
  return {for (final student in students) student.schoolName}.toList()..sort(
    (left, right) => foldForSearch(left).compareTo(foldForSearch(right)),
  );
}

LegsSummary? legsInShift(DriverStudent student, OperationShift? shift) {
  return summarizeSlots(student.slots.where((slot) => slot.shift == shift));
}

// The shift of the other way on each day ridden in [shift], as in full-time
// school: out in the morning, back in the afternoon. Null is a day without it.
Set<OperationShift?> otherLegShifts(
  DriverStudent student,
  OperationShift? shift,
) {
  return {
    for (final slot in student.slots)
      if (slot.shift == shift) otherLegShiftOf(student, slot),
  };
}

OperationShift? otherLegShiftOf(DriverStudent student, ScheduleSlot slot) {
  for (final other in student.slots) {
    final completesDay =
        other.weekday == slot.weekday &&
        other.leg != slot.leg &&
        other.shift != slot.shift;
    if (completesDay) return other.shift;
  }
  return null;
}

bool matchesStudentSearch(DriverStudent student, String query) {
  final folded = foldForSearch(query);
  return folded.isEmpty || foldForSearch(student.name).contains(folded);
}

List<DriverStudent> searchVanStudents(
  List<DriverStudent> students,
  String query,
) {
  return [
    for (final student in students)
      if (matchesStudentSearch(student, query)) student,
  ];
}

bool matchesStudentFilter(DriverStudent student, VanStudentFilter filter) {
  final inShift =
      filter.shifts.isEmpty ||
      shiftsOfStudent(student).any(filter.shifts.contains);
  final inSchool =
      filter.schools.isEmpty || filter.schools.contains(student.schoolName);
  return inShift && inSchool;
}

List<VanStudentShiftGroup> groupByShift(
  List<DriverStudent> students,
  VanStudentFilter filter,
) {
  final shifts = [
    for (final shift in shiftsInUse(students))
      if (filter.shifts.isEmpty || filter.shifts.contains(shift)) shift,
  ];
  final withoutShift = [
    for (final student in students)
      if (student.slots.isEmpty) student,
  ];
  return [
    for (final shift in shifts)
      VanStudentShiftGroup(
        shift: shift,
        students: [
          for (final student in students)
            if (shiftsOfStudent(student).contains(shift)) student,
        ],
      ),
    if (withoutShift.isNotEmpty)
      VanStudentShiftGroup(shift: null, students: withoutShift),
  ];
}

bool hasPendingMatch(DriverStudent student) {
  return student.familyStatus == FamilyStatus.familyJoined &&
      student.familyMatch != null;
}

List<DriverStudent> pendingStudents(List<DriverStudent> students) {
  return [
    for (final student in students)
      if (!student.familyStatus.hasFamily) student,
  ];
}

// The pending students to confirm, then the ones whose family is not in the
// app.
(List<DriverStudent>, List<DriverStudent>) splitByMatch(
  List<DriverStudent> pending,
) {
  final toConfirm = <DriverStudent>[];
  final outside = <DriverStudent>[];
  for (final student in pending) {
    (hasPendingMatch(student) ? toConfirm : outside).add(student);
  }
  return (toConfirm, outside);
}

// A student whose contract starts after today is not on the route yet.
bool startsAfter(DriverStudent student, DateTime today) {
  final startsOn = student.startsOn;
  if (startsOn == null) return false;
  return DateTime(
    startsOn.year,
    startsOn.month,
    startsOn.day,
  ).isAfter(DateTime(today.year, today.month, today.day));
}

// The students about to start, then the ones on the route.
(List<DriverStudent>, List<DriverStudent>) splitByStart(
  List<DriverStudent> students,
  DateTime today,
) {
  final upcoming = <DriverStudent>[];
  final onRoute = <DriverStudent>[];
  for (final student in students) {
    (startsAfter(student, today) ? upcoming : onRoute).add(student);
  }
  return (upcoming, onRoute);
}
