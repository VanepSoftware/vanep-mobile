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
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependent_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/domain/entities/dependent_guardian.dart';
import 'package:vanep_mobile/modules/dependents/domain/usecases/find_school_days.dart';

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
    })
    ..registerFactory<SharedDependentsCubit>(
      () => SharedDependentsCubit(
        findShared: FindSharedDependents(getIt<DependentGuardianRepository>()),
      ),
    )
    ..registerFactoryParam<SharedDependentCubit, SharedDependent, void>((
      shared,
      _,
    ) {
      final repository = getIt<DependentGuardianRepository>();
      return SharedDependentCubit(
        shared: shared,
        findSchoolDays: getIt<FindSchoolDays>(),
        findContract: FindGuardianContract(repository),
        leaveDependent: LeaveSharedDependent(repository),
      );
    });
}
