import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/unlinked_passenger.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/failures/driver_student_failure.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/repositories/driver_student_repository.dart';

class FindUnlinkedPassenger {
  const FindUnlinkedPassenger(this.repository);

  final DriverStudentRepository repository;

  Future<Result<DriverStudentFailure, UnlinkedPassenger>> call(String token) {
    return repository.findUnlinkedPassenger(token);
  }
}
