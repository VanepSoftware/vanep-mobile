import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/repositories/driver_student_repository.dart';

class AssignStudentVan {
  const AssignStudentVan(this.repository);

  final DriverStudentRepository repository;

  Future<Result<DriverStudentFailure, void>> call(
    String studentToken,
    String vehicleToken,
  ) {
    return repository.assignVan(studentToken, vehicleToken);
  }
}
