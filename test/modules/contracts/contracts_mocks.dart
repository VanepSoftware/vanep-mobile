import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/download_signed_contract_document.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/count_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/list_my_contracts.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/refuse_contract.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/driver_contracts_overview_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';

class MockContractRepository extends Mock implements ContractRepository {}

class MockContractRemoteDataSource extends Mock
    implements ContractRemoteDataSource {}

class MockContractDocumentCache extends Mock implements ContractDocumentCache {}

class MockFindContract extends Mock implements FindContract {}

class MockFindContractSummary extends Mock implements FindContractSummary {}

class MockFindSignatureLink extends Mock implements FindSignatureLink {}

class MockRefuseContract extends Mock implements RefuseContract {}

class MockContractDetailCubit extends MockCubit<ContractDetailState>
    implements ContractDetailCubit {}

class MockDownloadContractDocument extends Mock
    implements DownloadContractDocument {}

class MockDownloadSignedContractDocument extends Mock
    implements DownloadSignedContractDocument {}

class MockContractDocumentCubit extends MockCubit<ContractDocumentState>
    implements ContractDocumentCubit {}

class MockContractSigningCubit extends MockCubit<ContractSigningState>
    implements ContractSigningCubit {}

class MockListMyContracts extends Mock implements ListMyContracts {}

class MockCountMyContracts extends Mock implements CountMyContracts {}

class MockDriverContractsOverviewCubit
    extends MockCubit<DriverContractsOverviewState>
    implements DriverContractsOverviewCubit {}
