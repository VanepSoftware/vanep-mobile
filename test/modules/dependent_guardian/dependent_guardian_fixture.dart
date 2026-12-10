import 'package:dio/dio.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/dependent_guardian_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/guardian_invite_cubit.dart';

import 'dependent_guardian_mocks.dart';

DependentGuardianCubit ownerCubit(MockGuardianRepository repository) =>
    DependentGuardianCubit(
      dependentToken: 'dep-ana',
      findGuardian: FindDependentGuardian(repository),
      inviteGuardian: InviteDependentGuardian(repository),
      approveGuardian: ApproveDependentGuardian(repository),
      updatePermissions: UpdateGuardianPermissions(repository),
      removeGuardian: RemoveDependentGuardian(repository),
    );

GuardianInviteCubit guestCubit(MockGuardianRepository repository) =>
    GuardianInviteCubit(
      previewInvite: PreviewGuardianInvite(repository),
      acceptInvite: AcceptGuardianInvite(repository),
    );

const guardianEnvironment = Environment(
  authBaseUrl: 'http://api.test',
  oauthClientId: 'test',
);

const guardianUrl = 'http://api.test/api/dependent/dep-ana/guardian';

const schoolDaysOnly = GuardianPermissions(canEditSchoolDays: true);

final farFuture = DateTime.now().add(const Duration(days: 2));

DependentGuardian invitedGuardian({DateTime? expiresAt}) => DependentGuardian(
  status: GuardianStatus.invited,
  expiresAt: expiresAt ?? farFuture,
  permissions: schoolDaysOnly,
  code: 'K7P2QX9M',
);

DependentGuardian awaitingGuardian() => DependentGuardian(
  status: GuardianStatus.awaitingApproval,
  expiresAt: farFuture,
  permissions: schoolDaysOnly,
  guardianName: 'Bruno Lima',
);

DependentGuardian activeGuardian() => DependentGuardian(
  status: GuardianStatus.active,
  expiresAt: farFuture,
  permissions: schoolDaysOnly,
  guardianName: 'Bruno Lima',
);

GuardianInvitePreview invitePreview({bool duplicate = false}) =>
    GuardianInvitePreview(
      dependentName: 'Pedro Souza',
      ownerFirstName: 'Ana',
      expiresAt: farFuture,
      possibleDuplicate: duplicate,
    );

Map<String, dynamic> guardianJson({
  String status = 'INVITED',
  String? code = 'K7P2QX9M',
  String? guardianName,
}) => {
  'status': status,
  'expiresAt': '2026-12-11T15:00:00Z',
  'canEditSchoolDays': true,
  'canEditDetails': false,
  'canViewContract': true,
  'code': code,
  'guardianName': guardianName,
};

Response<T> okResponse<T>(T? body) =>
    Response<T>(requestOptions: RequestOptions(), statusCode: 200, data: body);

DioException apiProblem(int status, {String? code, String? detail}) =>
    DioException(
      requestOptions: RequestOptions(),
      response: Response(
        requestOptions: RequestOptions(),
        statusCode: status,
        data: code == null && detail == null
            ? null
            : {'status': status, 'code': code, 'detail': detail},
      ),
    );

DioException networkProblem() => DioException(
  requestOptions: RequestOptions(),
  type: DioExceptionType.connectionError,
);
