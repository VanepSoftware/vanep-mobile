import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/auth/domain/failures/personal_address_failure.dart';
import 'package:vanep_mobile/modules/auth/domain/repositories/personal_address_repository.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/personal_address_write.dart';
import 'package:vanep_mobile/modules/auth/data/datasources/personal_address_remote_datasource.dart';
import 'package:vanep_mobile/modules/auth/data/dtos/personal_address_dto.dart';

const Map<String, PersonalAddressFailure> _upsertFailuresByCode = {
  ApiErrorCodes.cityNotFound: PersonalAddressFailure.cityNotFound,
  ApiErrorCodes.validationFailed: PersonalAddressFailure.validation,
  ApiErrorCodes.locationAddressStreetRequired:
      PersonalAddressFailure.validation,
  ApiErrorCodes.requestBodyUnreadable: PersonalAddressFailure.validation,
  ApiErrorCodes.requestParameterInvalid: PersonalAddressFailure.validation,
};

bool isPersonalAddressAbsent(DioException exception) {
  return ApiProblem.fromDioException(exception)
      .matchesCode(ApiErrorCodes.locationAddressNotSet);
}

PersonalAddressFailure personalAddressTransportFailureFrom(
  DioException exception,
) {
  if (ApiProblem.fromDioException(exception).isNetworkFailure) {
    return PersonalAddressFailure.network;
  }
  return PersonalAddressFailure.unexpected;
}

PersonalAddressFailure personalAddressUpsertFailureFrom(
  DioException exception,
) {
  final problem = ApiProblem.fromDioException(exception);
  if (problem.isNetworkFailure) return PersonalAddressFailure.network;
  return problem.resolveByCode(_upsertFailuresByCode) ??
      PersonalAddressFailure.unexpected;
}

class PersonalAddressRepositoryImpl implements PersonalAddressRepository {
  const PersonalAddressRepositoryImpl({required this.remote});

  final PersonalAddressRemoteDataSource remote;

  @override
  Future<Result<PersonalAddressFailure, PersonalAddress?>>
  findMyAddress() async {
    try {
      return Ok(personalAddressFromDto(await remote.fetchMyAddress()));
    } on DioException catch (exception) {
      if (isPersonalAddressAbsent(exception)) {
        return const Ok(null);
      }
      return Err(personalAddressTransportFailureFrom(exception));
    }
  }

  @override
  Future<Result<PersonalAddressFailure, PersonalAddress>> upsertMyAddress(
    PersonalAddressWrite write,
  ) async {
    try {
      return Ok(personalAddressFromDto(await remote.upsertMyAddress(write)));
    } on DioException catch (exception) {
      return Err(personalAddressUpsertFailureFrom(exception));
    }
  }

  @override
  Future<Result<PersonalAddressFailure, void>> deleteMyAddress() async {
    try {
      await remote.deleteMyAddress();
      return const Ok(null);
    } on DioException catch (exception) {
      return Err(personalAddressTransportFailureFrom(exception));
    }
  }
}
