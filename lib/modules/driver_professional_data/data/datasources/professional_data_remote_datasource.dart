import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/driver_professional_data/data/dtos/driver_professional_data_dto.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/entities/driver_professional_data.dart';

class ProfessionalDataRemoteDataSource {
  ProfessionalDataRemoteDataSource({
    required this.dio,
    required this.environment,
  });

  final Dio dio;
  final Environment environment;

  Future<DriverProfessionalData> fetch(String driverToken) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.driverEndpoint(driverToken),
    );
    return professionalDataFromJson(response.data ?? const {});
  }

  Future<DriverProfessionalData> update(DriverProfessionalData data) async {
    final response = await dio.put<Map<String, dynamic>>(
      environment.driverEndpoint(data.token),
      data: professionalDataToJson(data),
    );
    return professionalDataFromJson(response.data ?? const {});
  }
}
