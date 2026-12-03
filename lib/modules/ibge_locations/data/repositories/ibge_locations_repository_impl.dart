import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/entities/brazilian_city.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/entities/brazilian_state.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/entities/cep_lookup.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/entities/ibge_locations_page.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/failures/cep_failure.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/failures/ibge_locations_failure.dart';
import 'package:vanep_mobile/modules/ibge_locations/domain/repositories/ibge_locations_repository.dart';
import 'package:vanep_mobile/modules/ibge_locations/data/datasources/ibge_locations_remote_datasource.dart';

const Map<String, CepFailure> _cepFailuresByCode = {
  ApiErrorCodes.cepInvalid: CepFailure.invalidFormat,
  ApiErrorCodes.validationFailed: CepFailure.invalidFormat,
  ApiErrorCodes.requestParameterInvalid: CepFailure.invalidFormat,
  ApiErrorCodes.cepIbgeNotFound: CepFailure.cityNotInCatalog,
  ApiErrorCodes.cepNotFound: CepFailure.notFound,
  ApiErrorCodes.cepRateLimited: CepFailure.rateLimited,
  ApiErrorCodes.requestRateLimited: CepFailure.rateLimited,
  ApiErrorCodes.cepLookupFailed: CepFailure.unavailable,
};

const Map<String, IbgeLocationsFailure> _locationsFailuresByCode = {
  ApiErrorCodes.cityUfRequired: IbgeLocationsFailure.ufMissing,
  ApiErrorCodes.validationFailed: IbgeLocationsFailure.ufMissing,
  ApiErrorCodes.requestParameterInvalid: IbgeLocationsFailure.ufMissing,
  ApiErrorCodes.stateUfNotFound: IbgeLocationsFailure.ufNotFound,
  ApiErrorCodes.stateNotFound: IbgeLocationsFailure.ufNotFound,
};

CepFailure cepFailureFrom(DioException exception) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return CepFailure.network;
  return problem.resolveByCode(_cepFailuresByCode) ?? CepFailure.unexpected;
}

IbgeLocationsFailure ibgeLocationsFailureFrom(DioException exception) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return IbgeLocationsFailure.network;
  return problem.resolveByCode(_locationsFailuresByCode) ??
      IbgeLocationsFailure.unexpected;
}

class IbgeLocationsRepositoryImpl implements IbgeLocationsRepository {
  const IbgeLocationsRepositoryImpl({required this.remote});

  final IbgeLocationsRemoteDataSource remote;

  @override
  Future<Result<CepFailure, CepLookup>> lookupCep(String cep) async {
    try {
      return Ok(await remote.lookupCep(cep));
    } on DioException catch (exception) {
      return Err(cepFailureFrom(exception));
    }
  }

  @override
  Future<Result<IbgeLocationsFailure, IbgeLocationsPage<BrazilianState>>>
  listStates({required int page, required int size}) async {
    try {
      return Ok(await remote.listStates(page: page, size: size));
    } on DioException catch (exception) {
      return Err(ibgeLocationsFailureFrom(exception));
    }
  }

  @override
  Future<Result<IbgeLocationsFailure, IbgeLocationsPage<BrazilianCity>>>
  listCities({
    required String uf,
    String? search,
    required int page,
    required int size,
  }) async {
    try {
      return Ok(
        await remote.listCities(uf: uf, search: search, page: page, size: size),
      );
    } on DioException catch (exception) {
      return Err(ibgeLocationsFailureFrom(exception));
    }
  }
}
