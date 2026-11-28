import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_document_cache.dart';
import 'package:vanep_mobile/modules/contracts/data/datasources/contract_remote_datasource.dart';
import 'package:vanep_mobile/modules/contracts/domain/repositories/contract_repository.dart';

class MockContractRepository extends Mock implements ContractRepository {}

class MockContractRemoteDataSource extends Mock
    implements ContractRemoteDataSource {}

class MockContractDocumentCache extends Mock implements ContractDocumentCache {}
