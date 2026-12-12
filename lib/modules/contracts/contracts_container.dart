import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/data/repositories/contract_repository_impl.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_signed_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/refuse_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

const signedContractDocumentName = 'signedContractDocument';

void registerContractsDependencies(GetIt getIt) {
  getIt
    ..registerLazySingleton<ContractRepository>(
      () => ContractRepositoryImpl(
        remote: ContractRemoteDataSource(
          dio: getIt<Dio>(instanceName: authenticatedDioName),
          environment: getIt<Environment>(),
          documentCache: ContractDocumentCache(),
        ),
      ),
    )
    ..registerFactory<FindContract>(
      () => FindContract(getIt<ContractRepository>()),
    )
    ..registerFactory<FindContractSummary>(
      () => FindContractSummary(getIt<ContractRepository>()),
    )
    ..registerFactory<DownloadContractDocument>(
      () => DownloadContractDocument(getIt<ContractRepository>()),
    )
    ..registerFactory<FindContractsOfLink>(
      () => FindContractsOfLink(getIt<ContractRepository>()),
    )
    ..registerFactory<ListMyContracts>(
      () => ListMyContracts(getIt<ContractRepository>()),
    )
    ..registerFactory<CountMyContracts>(
      () => CountMyContracts(getIt<ContractRepository>()),
    )
    ..registerFactory<FindSignatureLink>(
      () => FindSignatureLink(getIt<ContractRepository>()),
    )
    ..registerFactory<RefuseContract>(
      () => RefuseContract(getIt<ContractRepository>()),
    )
    ..registerFactory<DownloadSignedContractDocument>(
      () => DownloadSignedContractDocument(getIt<ContractRepository>()),
    )
    ..registerFactory<ClientContractsCubit>(
      () => ClientContractsCubit(
        countMyContracts: getIt<CountMyContracts>(),
        listMyContracts: getIt<ListMyContracts>(),
      ),
    )
    ..registerFactory<DriverContractsOverviewCubit>(
      () => DriverContractsOverviewCubit(
        countMyContracts: getIt<CountMyContracts>(),
        listMyContracts: getIt<ListMyContracts>(),
      ),
    )
    ..registerFactoryParam<ContractGroupCubit, ContractListGroup, void>(
      (group, _) => ContractGroupCubit(
        listMyContracts: getIt<ListMyContracts>(),
        group: group,
      ),
    )
    ..registerFactoryParam<ContractDetailCubit, String, bool?>(
      (contractToken, canRequestSignatureLink) => ContractDetailCubit(
        contractToken: contractToken,
        findContract: getIt<FindContract>(),
        findContractSummary: getIt<FindContractSummary>(),
        findSignatureLink: getIt<FindSignatureLink>(),
        canRequestSignatureLink: canRequestSignatureLink ?? true,
      ),
    )
    ..registerFactoryParam<ContractDocumentCubit, String, String>(
      (contractToken, version) => ContractDocumentCubit(
        contractToken: contractToken,
        version: version,
        downloadContractDocument: getIt<DownloadContractDocument>(),
      ),
    )
    ..registerFactoryParam<ContractDocumentCubit, String, String>(
      (contractToken, version) => ContractDocumentCubit(
        contractToken: contractToken,
        version: version,
        downloadContractDocument: getIt<DownloadContractDocument>(),
        downloadSignedContractDocument: getIt<DownloadSignedContractDocument>(),
        source: ContractDocumentSource.signed,
      ),
      instanceName: signedContractDocumentName,
    )
    ..registerFactoryParam<ContractSigningCubit, String, bool?>(
      (contractToken, canRequestSignatureLink) => ContractSigningCubit(
        contractToken: contractToken,
        findSignatureLink: getIt<FindSignatureLink>(),
        browser: const InAppBrowserOpener(),
        canRequestSignatureLink: canRequestSignatureLink ?? true,
      ),
    )
    ..registerFactoryParam<ContractRefusalCubit, String, void>(
      (contractToken, _) => ContractRefusalCubit(
        contractToken: contractToken,
        refuseContract: getIt<RefuseContract>(),
      ),
    )
    ..registerFactory<ContractReviewCubit>(ContractReviewCubit.new);
}
