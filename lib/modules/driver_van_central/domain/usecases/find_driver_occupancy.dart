import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/failures/van_central_failure.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/repositories/van_central_repository.dart';

class FindDriverOccupancy {
  const FindDriverOccupancy(this.repository);

  final VanCentralRepository repository;

  Future<Result<VanCentralFailure, DriverOccupancy>> call() {
    return repository.findOccupancy();
  }

  Future<Result<VanCentralFailure, DriverOccupancy>> ofVan(
    String vehicleToken,
  ) {
    return repository.findVanOccupancy(vehicleToken);
  }
}
