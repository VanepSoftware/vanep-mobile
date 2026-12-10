import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependents/data/datasources/dependent_remote_datasource.dart';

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

  Future<List<SharedDependent>> fetchShared() async {
    final response = await dio.get<List<dynamic>>(
      environment.sharedDependentsEndpoint,
    );
    return [
      for (final entry
          in (response.data ?? const []).whereType<Map<String, dynamic>>())
        readSharedDependent(entry),
    ];
  }

  Future<GuardianContract> fetchContract(String dependentToken) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.dependentContractEndpoint(dependentToken),
    );
    return readGuardianContract(response.data);
  }

  Future<void> leave(String dependentToken) async {
    await dio.delete<void>(
      environment.sharedDependentLeaveEndpoint(dependentToken),
    );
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

SharedDependent readSharedDependent(Map<String, dynamic> json) {
  final access = json['guardianAccess'] as Map<String, dynamic>? ?? const {};
  return SharedDependent(
    dependent: readDependent(json),
    ownerName: access['ownerName'] as String? ?? '',
    permissions: guardianPermissionsFromJson(access),
  );
}

GuardianContract readGuardianContract(Map<String, dynamic>? json) {
  if (json == null) throw const FormatException('Empty contract payload.');
  final item = json['item'] as Map<String, dynamic>? ?? const {};
  final street = item['pickupStreet'] as String? ?? '';
  final number = item['pickupNumber'] as String?;
  final city = item['pickupCityName'] as String? ?? '';
  return GuardianContract(
    driverName: json['driverName'] as String? ?? '',
    startsOn: DateTime.parse(json['startsOn'] as String),
    endsOn: DateTime.parse(json['endsOn'] as String),
    schoolName: item['schoolName'] as String? ?? '',
    pickup: [
      if (number == null || number.isEmpty) street else '$street, $number',
      city,
    ].where((part) => part.isNotEmpty).join(' · '),
  );
}
