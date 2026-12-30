import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';
import 'package:vanep_mobile/modules/drivers/domain/repositories/driver_repository.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';

class ListDriverRatings {
  const ListDriverRatings(this.repository);

  final DriverRepository repository;

  Future<Result<DriverFailure, DriverRatingListPage>> call(
    String driverToken, {
    required int page,
  }) {
    return repository.listRatings(driverToken, page: page);
  }
}
