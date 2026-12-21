import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_dto.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';
import 'package:vanep_mobile/modules/drivers/domain/value_objects/driver_rating_list_page.dart';

const driverRatingsPageSize = 20;

class DriverRemoteDataSource {
  DriverRemoteDataSource({required this.dio, required this.environment});

  final Dio dio;
  final Environment environment;

  Future<List<DriverDto>> fetchRecentDrivers({required int limit}) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.driversRecommendedEndpoint,
      queryParameters: {'size': limit},
    );
    final content = response.data?['content'] as List<dynamic>? ?? const [];
    return content
        .map((item) => DriverDto.fromJson(item as Map<String, Object?>))
        .toList();
  }

  Future<DriverProfileDto> fetchProfile(String driverToken) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.driverProfileEndpoint(driverToken),
    );
    return DriverProfileDto.fromJson(response.data ?? const {});
  }

  Future<DriverRatingListPage> fetchRatings(
    String driverToken, {
    required int page,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.driverPublicRatingsEndpoint(driverToken),
      queryParameters: {'page': page, 'size': driverRatingsPageSize},
    );
    return readDriverRatingListPage(response.data);
  }
}

DriverRatingListPage readDriverRatingListPage(Map<String, dynamic>? body) {
  final isLast = body?['last'];
  if (isLast is! bool) throw FormatException('Unreadable page end.', body);
  final content = body?['content'];
  if (content is! List) throw FormatException('Unreadable page.', body);
  return DriverRatingListPage(
    items: [
      for (final entry in content)
        DriverProfileRatingDto.fromJson(
          Map<String, Object?>.from(entry as Map),
        ),
    ],
    isLast: isLast,
  );
}
