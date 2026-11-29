import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_professional_data/data/datasources/professional_data_remote_datasource.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/repositories/professional_data_repository.dart';

class ProfessionalDataRepositoryImpl implements ProfessionalDataRepository {
  ProfessionalDataRepositoryImpl({required this.remote});

  final ProfessionalDataRemoteDataSource remote;

  @override
  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> find(
    String driverToken,
  ) => _guard(() => remote.fetch(driverToken));

  @override
  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> save(
    DriverProfessionalData data,
  ) => _guard(() => remote.update(data));

  Future<Result<ProfessionalDataFailure, DriverProfessionalData>> _guard(
    Future<DriverProfessionalData> Function() call,
  ) async {
    try {
      return Ok(await call());
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      return Err(
        status != null && status >= 400 && status < 500
            ? ProfessionalDataFailure.rejected
            : ProfessionalDataFailure.network,
      );
    }
  }
}
