import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/find_driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_home/domain/usecases/rate_driver.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_remote_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/repositories/client_vans_repository_impl.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/domain/usecases/find_my_client_vans.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_cubit.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';

void registerClientVansDependencies(GetIt getIt) {
  final environment = getIt<Environment>();
  final authenticatedDio = getIt<Dio>(instanceName: authenticatedDioName);

  getIt
    ..registerSingleton<ClientVansDataSource>(
      ClientVansRemoteDataSource(
        dio: authenticatedDio,
        environment: environment,
        findContractsOfLink: getIt<FindContractsOfLink>(),
      ),
    )
    ..registerSingleton<ClientVansRepository>(
      ClientVansRepositoryImpl(dataSource: getIt<ClientVansDataSource>()),
    )
    ..registerFactory<FindMyClientVans>(
      () => FindMyClientVans(getIt<ClientVansRepository>()),
    )
    ..registerFactory<ClientVansCubit>(
      () => ClientVansCubit(findMyClientVans: getIt<FindMyClientVans>()),
    )
    ..registerFactory<FindContractCredentials>(
      () => FindContractCredentials(getIt<ClientVansRepository>()),
    )
    ..registerFactoryParam<DriverRatingCubit, String, void>(
      (driverToken, _) => DriverRatingCubit(
        findAvailability: getIt<FindDriverRatingAvailability>(),
        rateDriver: getIt<RateDriver>(),
        driverToken: driverToken,
      ),
    )
    ..registerFactoryParam<ContractCredentialsCubit, String, void>(
      (contractToken, _) => ContractCredentialsCubit(
        findContractCredentials: getIt<FindContractCredentials>(),
        contractToken: contractToken,
      ),
    );
}
