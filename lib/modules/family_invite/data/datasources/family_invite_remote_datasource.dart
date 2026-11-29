import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/family_invite/domain/entities/family_invite_preview.dart';

class FamilyInviteRemoteDataSource {
  FamilyInviteRemoteDataSource({required this.dio, required this.environment});

  final Dio dio;
  final Environment environment;

  Future<FamilyInvitePreview> fetchPreview(String code) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.familyInviteEndpoint(code),
    );
    final json = response.data ?? const {};
    return FamilyInvitePreview(
      driverFirstName: json['driverFirstName'] as String? ?? '',
      schoolName: json['schoolName'] as String?,
      studentFirstName: json['studentFirstName'] as String?,
    );
  }

  Future<void> accept({
    required String code,
    required String dependentToken,
  }) async {
    await dio.post<Map<String, dynamic>>(
      environment.familyInviteAcceptEndpoint(code),
      data: {'dependentToken': dependentToken},
    );
  }
}
