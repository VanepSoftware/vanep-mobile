abstract class DriverAttendance {
  bool get acceptingStudents;

  // Only an approved driver can start accepting new students.
  bool get approved;

  int? get basePriceCents;
}
