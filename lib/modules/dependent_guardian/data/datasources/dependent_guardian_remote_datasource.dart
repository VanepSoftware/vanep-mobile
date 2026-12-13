import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';

class DependentGuardianRemoteDataSource {
  DependentGuardianRemoteDataSource({
    required this.dio,
    required this.environment,
  });

  final Dio dio;
  final Environment environment;

  Future<DependentGuardian> fetchGuardian(String dependentToken) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.dependentGuardianEndpoint(dependentToken),
    );
    return readDependentGuardian(response.data);
  }

  Future<DependentGuardian> invite({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      environment.dependentGuardianInviteEndpoint(dependentToken),
      data: guardianPermissionsToJson(permissions),
    );
    return readDependentGuardian(response.data);
  }

  Future<DependentGuardian> approve(String dependentToken) async {
    final response = await dio.post<Map<String, dynamic>>(
      '${environment.dependentGuardianEndpoint(dependentToken)}/approve',
    );
    return readDependentGuardian(response.data);
  }

  Future<DependentGuardian> updatePermissions({
    required String dependentToken,
    required GuardianPermissions permissions,
  }) async {
    final response = await dio.put<Map<String, dynamic>>(
      '${environment.dependentGuardianEndpoint(dependentToken)}/permissions',
      data: guardianPermissionsToJson(permissions),
    );
    return readDependentGuardian(response.data);
  }

  Future<void> remove(String dependentToken) async {
    await dio.delete<void>(
      environment.dependentGuardianEndpoint(dependentToken),
    );
  }

  Future<GuardianInvitePreview> fetchPreview(String code) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.guardianInviteEndpoint(code),
    );
    final json = response.data ?? const {};
    return GuardianInvitePreview(
      dependentName: json['dependentName'] as String? ?? '',
      ownerFirstName: json['ownerFirstName'] as String? ?? '',
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      possibleDuplicate: json['possibleDuplicate'] as bool? ?? false,
    );
  }

  Future<void> accept(String code) async {
    await dio.post<void>('${environment.guardianInviteEndpoint(code)}/accept');
  }
}

Map<String, bool> guardianPermissionsToJson(GuardianPermissions permissions) =>
    {
      'canEditSchoolDays': permissions.canEditSchoolDays,
      'canEditDetails': permissions.canEditDetails,
      'canViewContract': permissions.canViewContract,
    };

GuardianPermissions guardianPermissionsFromJson(Map<String, dynamic> json) =>
    GuardianPermissions(
      canEditSchoolDays: json['canEditSchoolDays'] as bool? ?? false,
      canEditDetails: json['canEditDetails'] as bool? ?? false,
      canViewContract: json['canViewContract'] as bool? ?? false,
    );

DependentGuardian readDependentGuardian(Map<String, dynamic>? json) {
  if (json == null) throw const FormatException('Empty guardian payload.');
  return DependentGuardian(
    status: GuardianStatus.fromApi(json['status'] as String?),
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    permissions: guardianPermissionsFromJson(json),
    code: json['code'] as String?,
    guardianName: json['guardianName'] as String?,
  );
}
