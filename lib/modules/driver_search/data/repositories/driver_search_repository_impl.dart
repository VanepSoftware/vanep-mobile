import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_search/domain/entities/driver_search_page.dart';
import 'package:vanep_mobile/modules/driver_search/domain/failures/driver_search_failure.dart';
import 'package:vanep_mobile/modules/driver_search/domain/repositories/driver_search_repository.dart';
import 'package:vanep_mobile/modules/driver_search/data/datasources/driver_search_remote_datasource.dart';

const Map<String, DriverSearchFailure> _failuresByCode = {
  ApiErrorCodes.locationCityUnmatched: DriverSearchFailure.cityUnmatched,
  ApiErrorCodes.locationPlaceRateLimited: DriverSearchFailure.rateLimited,
  ApiErrorCodes.requestRateLimited: DriverSearchFailure.rateLimited,
  ApiErrorCodes.locationPlaceNotResolvable:
      DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.locationPlaceNotFound: DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.locationCountryUnsupported:
      DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.locationStateUnsupported: DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.locationComponentUnknownType:
      DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.validationFailed: DriverSearchFailure.placeNotResolved,
  ApiErrorCodes.requestParameterInvalid: DriverSearchFailure.placeNotResolved,
};

DriverSearchFailure driverSearchFailureFrom(DioException exception) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return DriverSearchFailure.network;
  return problem.resolveByCode(_failuresByCode) ??
      DriverSearchFailure.unexpected;
}

class DriverSearchRepositoryImpl implements DriverSearchRepository {
  const DriverSearchRepositoryImpl({required this.remote});

  final DriverSearchRemoteDataSource remote;

  @override
  Future<Result<DriverSearchFailure, DriverSearchPage>> searchByPlace(
    String placeId,
    String? sessionToken, {
    int page = 0,
  }) async {
    try {
      return Ok(await remote.searchByPlace(placeId, sessionToken, page: page));
    } on DioException catch (exception) {
      return Err(driverSearchFailureFrom(exception));
    }
  }

  @override
  Future<Result<DriverSearchFailure, DriverSearchPage>> fetchRecommended({
    int page = 0,
  }) async {
    try {
      return Ok(await remote.fetchRecommended(page: page));
    } on DioException catch (exception) {
      return Err(driverSearchFailureFrom(exception));
    }
  }
}
