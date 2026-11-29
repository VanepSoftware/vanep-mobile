import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/dependents/domain/usecases/find_my_dependents.dart';
import 'package:vanep_mobile/modules/family_invite/data/datasources/family_invite_remote_datasource.dart';
import 'package:vanep_mobile/modules/family_invite/data/repositories/family_invite_repository_impl.dart';
import 'package:vanep_mobile/modules/family_invite/domain/repositories/family_invite_repository.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/accept_family_invite.dart';
import 'package:vanep_mobile/modules/family_invite/domain/usecases/preview_family_invite.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/cubit/family_invite_cubit.dart';

void registerFamilyInviteDependencies(GetIt getIt) {
  getIt
    ..registerSingleton<FamilyInviteRepository>(
      FamilyInviteRepositoryImpl(
        remote: FamilyInviteRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
        ),
      ),
    )
    ..registerFactory<PreviewFamilyInvite>(
      () => PreviewFamilyInvite(getIt<FamilyInviteRepository>()),
    )
    ..registerFactory<AcceptFamilyInvite>(
      () => AcceptFamilyInvite(getIt<FamilyInviteRepository>()),
    )
    ..registerFactory<FamilyInviteCubit>(
      () => FamilyInviteCubit(
        previewFamilyInvite: getIt<PreviewFamilyInvite>(),
        acceptFamilyInvite: getIt<AcceptFamilyInvite>(),
        findMyDependents: getIt<FindMyDependents>(),
      ),
    );
}
