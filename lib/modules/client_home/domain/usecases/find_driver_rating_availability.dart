import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_home/domain/failures/client_home_failure.dart';
import 'package:vanep_mobile/modules/client_home/domain/repositories/driver_rating_repository.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/driver_rating_availability.dart';

class FindDriverRatingAvailability {
  const FindDriverRatingAvailability({required this.repository});

  final DriverRatingRepository repository;

  Future<Result<ClientHomeFailure, DriverRatingAvailability>> call(
    String driverToken,
  ) {
    return repository.findAvailability(driverToken);
  }
}
