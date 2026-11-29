import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/driver_professional_data/data/datasources/professional_data_remote_datasource.dart';
import 'package:vanep_mobile/modules/driver_professional_data/data/repositories/professional_data_repository_impl.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/repositories/professional_data_repository.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/find_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/domain/usecases/save_professional_data.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_edit_cubit.dart';

import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/change_accepting_students.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/usecases/find_driver_attendance.dart';
import 'package:vanep_mobile/modules/profile/domain/usecases/get_profile_summary.dart';

void registerDriverProfessionalDataDependencies(GetIt getIt) {
  getIt.registerFactory<ProfessionalDataCubit>(
    () => ProfessionalDataCubit(
      getProfileSummary: getIt<GetProfileSummary>(),
      findDriverAttendance: getIt<FindDriverAttendance>(),
      changeAcceptingStudents: getIt<ChangeAcceptingStudents>(),
    ),
  );

  getIt
    ..registerSingleton<ProfessionalDataRepository>(
      ProfessionalDataRepositoryImpl(
        remote: ProfessionalDataRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
        ),
      ),
    )
    ..registerFactory<FindProfessionalData>(
      () => FindProfessionalData(getIt<ProfessionalDataRepository>()),
    )
    ..registerFactory<SaveProfessionalData>(
      () => SaveProfessionalData(getIt<ProfessionalDataRepository>()),
    )
    ..registerFactoryParam<ProfessionalDataEditCubit, String, void>(
      (driverToken, _) => ProfessionalDataEditCubit(
        driverToken: driverToken,
        findProfessionalData: getIt<FindProfessionalData>(),
        saveProfessionalData: getIt<SaveProfessionalData>(),
      ),
    );
}
