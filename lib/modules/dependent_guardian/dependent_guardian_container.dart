import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/datasources/dependent_guardian_remote_datasource.dart';
import 'package:vanep_mobile/modules/dependent_guardian/data/repositories/dependent_guardian_repository_impl.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/repositories/dependent_guardian_repository.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/usecases/dependent_guardian_usecases.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/dependent_guardian_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/guardian_invite_cubit.dart';

void registerDependentGuardianDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<DependentGuardianRepository>(
      DependentGuardianRepositoryImpl(
        remote: DependentGuardianRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
        ),
      ),
    )
    ..registerFactoryParam<DependentGuardianCubit, String, void>((
      dependentToken,
      _,
    ) {
      final repository = getIt<DependentGuardianRepository>();
      return DependentGuardianCubit(
        dependentToken: dependentToken,
        findGuardian: FindDependentGuardian(repository),
        inviteGuardian: InviteDependentGuardian(repository),
        approveGuardian: ApproveDependentGuardian(repository),
        updatePermissions: UpdateGuardianPermissions(repository),
        removeGuardian: RemoveDependentGuardian(repository),
      );
    })
    ..registerFactory<GuardianInviteCubit>(() {
      final repository = getIt<DependentGuardianRepository>();
      return GuardianInviteCubit(
        previewInvite: PreviewGuardianInvite(repository),
        acceptInvite: AcceptGuardianInvite(repository),
      );
    });
}
