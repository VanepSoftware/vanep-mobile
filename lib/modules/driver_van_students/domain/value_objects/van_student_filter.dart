import 'package:equatable/equatable.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';

class VanStudentFilter extends Equatable {
  const VanStudentFilter({this.shifts = const {}, this.schools = const {}});

  final Set<OperationShift> shifts;
  final Set<String> schools;

  int get count => shifts.length + schools.length;

  VanStudentFilter toggleShift(OperationShift shift) {
    return VanStudentFilter(shifts: toggled(shifts, shift), schools: schools);
  }

  VanStudentFilter toggleSchool(String school) {
    return VanStudentFilter(shifts: shifts, schools: toggled(schools, school));
  }

  // An option that is gone after a reload cannot be turned off in the sheet.
  VanStudentFilter keepOnly({
    required Iterable<OperationShift> shifts,
    required Iterable<String> schools,
  }) {
    return VanStudentFilter(
      shifts: this.shifts.intersection(shifts.toSet()),
      schools: this.schools.intersection(schools.toSet()),
    );
  }

  @override
  List<Object?> get props => [shifts, schools];
}

Set<T> toggled<T>(Set<T> values, T value) {
  return values.contains(value)
      ? ({...values}..remove(value))
      : {...values, value};
}
