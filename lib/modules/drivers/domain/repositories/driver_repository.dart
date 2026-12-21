import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';

abstract class DriverRepository {
  Future<Result<DriverFailure, List<Driver>>> fetchRecentDrivers({int limit});

  Future<Result<DriverFailure, DriverProfile>> findProfile(String driverToken);

  Future<Result<DriverFailure, DriverRatingListPage>> listRatings(
    String driverToken, {
    required int page,
  });
}
