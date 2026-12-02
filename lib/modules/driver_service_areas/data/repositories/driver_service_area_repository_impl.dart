import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/entities/service_area.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/entities/service_area_draft.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/failures/service_area_failure.dart';
import 'package:vanep_mobile/modules/driver_service_areas/domain/repositories/driver_service_area_repository.dart';
import 'package:vanep_mobile/modules/driver_service_areas/data/datasources/driver_service_area_remote_datasource.dart';

const Map<String, ServiceAreaFailure> _failuresByCode = {
  ApiErrorCodes.locationCityUnmatched: ServiceAreaFailure.cityUnmatched,
  ApiErrorCodes.driverServiceAreaAreasTooMany: ServiceAreaFailure.tooManyAreas,
  ApiErrorCodes.driverServiceAreaDistrictRequired:
      ServiceAreaFailure.districtRequired,
  ApiErrorCodes.locationPlaceRateLimited: ServiceAreaFailure.rateLimited,
  ApiErrorCodes.requestRateLimited: ServiceAreaFailure.rateLimited,
  ApiErrorCodes.driverServiceAreaAreaTokenUnknown:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.driverServiceAreaAreasRequired:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.driverServiceAreaItemInvalid:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.driverServiceAreaPlaceIdTooLong:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.driverServiceAreaAreaTokenTooLong:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.driverServiceAreaSessionTokenTooLong:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.locationPlaceNotResolvable: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.locationPlaceNotFound: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.locationCountryUnsupported: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.locationStateUnsupported: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.locationComponentUnknownType:
      ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.validationFailed: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.requestBodyUnreadable: ServiceAreaFailure.placeNotResolved,
  ApiErrorCodes.requestParameterInvalid: ServiceAreaFailure.placeNotResolved,
};

ServiceAreaFailure serviceAreaFailureFrom(DioException exception) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return ServiceAreaFailure.network;
  return problem.resolveByCode(_failuresByCode) ??
      ServiceAreaFailure.unexpected;
}

class DriverServiceAreaRepositoryImpl implements DriverServiceAreaRepository {
  const DriverServiceAreaRepositoryImpl({required this.remote});

  final DriverServiceAreaRemoteDataSource remote;

  @override
  Future<Result<ServiceAreaFailure, List<ServiceArea>>> findMyAreas() async {
    try {
      return Ok(await remote.fetchMyAreas());
    } on DioException catch (exception) {
      return Err(serviceAreaFailureFrom(exception));
    }
  }

  @override
  Future<Result<ServiceAreaFailure, List<ServiceArea>>> replaceMyAreas(
    List<ServiceAreaDraft> drafts,
  ) async {
    try {
      return Ok(await remote.replaceMyAreas(drafts));
    } on DioException catch (exception) {
      return Err(serviceAreaFailureFrom(exception));
    }
  }
}
