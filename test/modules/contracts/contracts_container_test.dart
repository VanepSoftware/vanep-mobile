import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/modules/contracts/contracts_container.dart';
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
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/client_contracts_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

void main() {
  test('resolves the repository and every use case', () {
    final getIt = GetIt.asNewInstance()
      ..registerSingleton<Environment>(
        const Environment(
          authBaseUrl: 'https://api.example.com',
          oauthClientId: 'test-client',
        ),
      )
      ..registerSingleton<Dio>(Dio(), instanceName: authenticatedDioName);
    registerContractsDependencies(getIt);

    expect(getIt<ContractRepository>(), same(getIt<ContractRepository>()));
    expect(getIt<FindContract>(), isA<FindContract>());
    expect(getIt<FindContractSummary>(), isA<FindContractSummary>());
    expect(getIt<DownloadContractDocument>(), isA<DownloadContractDocument>());
    expect(getIt<FindContractsOfLink>(), isA<FindContractsOfLink>());
    expect(getIt<FindSignatureLink>(), isA<FindSignatureLink>());
    expect(getIt<ListMyContracts>(), isA<ListMyContracts>());
    expect(getIt<CountMyContracts>(), isA<CountMyContracts>());
    expect(getIt<RefuseContract>(), isA<RefuseContract>());
    expect(
      getIt<DownloadSignedContractDocument>(),
      isA<DownloadSignedContractDocument>(),
    );
    expect(getIt<ClientContractsCubit>(), isA<ClientContractsCubit>());
    expect(
      getIt<DriverContractsOverviewCubit>(),
      isA<DriverContractsOverviewCubit>(),
    );
    expect(
      getIt<ContractGroupCubit>(param1: ContractListGroup.closed).group,
      ContractListGroup.closed,
    );
    final detail = getIt<ContractDetailCubit>(param1: 'c1');
    expect(detail.contractToken, 'c1');
    expect(detail.canRequestSignatureLink, isTrue);
    expect(
      getIt<ContractDetailCubit>(
        param1: 'c1',
        param2: false,
      ).canRequestSignatureLink,
      isFalse,
    );
    expect(
      getIt<ContractDocumentCubit>(param1: 'c1', param2: 'abc').version,
      'abc',
    );
    expect(
      getIt<ContractDocumentCubit>(param1: 'c1', param2: 'abc').source,
      ContractDocumentSource.original,
    );
    final signed = getIt<ContractDocumentCubit>(
      instanceName: signedContractDocumentName,
      param1: 'c1',
      param2: 'sha',
    );
    expect(signed.source, ContractDocumentSource.signed);
    expect(signed.version, 'sha');
    expect(getIt<ContractReviewCubit>(), isA<ContractReviewCubit>());
    final signing = getIt<ContractSigningCubit>(param1: 'c1');
    expect(signing.contractToken, 'c1');
    expect(signing.canRequestSignatureLink, isTrue);
    expect(
      getIt<ContractSigningCubit>(
        param1: 'c1',
        param2: false,
      ).canRequestSignatureLink,
      isFalse,
    );
  });
}
