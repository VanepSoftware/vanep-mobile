import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_remote_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';

const Map<String, ClientVansFailure> _failuresByCode = {
  ApiErrorCodes.authUnauthenticated: ClientVansFailure.unauthenticated,
  ApiErrorCodes.authForbidden: ClientVansFailure.unauthenticated,
};

class ClientVansRepositoryImpl implements ClientVansRepository {
  const ClientVansRepositoryImpl({required this.dataSource});

  final ClientVansDataSource dataSource;

  @override
  Future<Result<ClientVansFailure, List<ClientVan>>> findMyVans() async {
    try {
      final vans = await dataSource.fetchMyVans();
      return Ok(vans);
    } on ContractsOfLinkUnavailable catch (e) {
      return Err(clientVansFailureOfContracts(e.failure));
    } on DioException catch (e) {
      return Err(_failureOf(e));
    } catch (_) {
      return const Err(ClientVansFailure.unexpected);
    }
  }

  @override
  Future<Result<ClientVansFailure, ContractCredentials>>
  findContractCredentials(String contractToken) async {
    try {
      return Ok(await dataSource.fetchContractCredentials(contractToken));
    } on DioException catch (e) {
      return Err(_failureOf(e));
    } catch (_) {
      return const Err(ClientVansFailure.unexpected);
    }
  }

  ClientVansFailure _failureOf(DioException e) {
    final problem = ApiProblem.fromDioException(e);
    if (problem.isNetworkFailure) return ClientVansFailure.network;
    return _failuresByCode[problem.code] ?? ClientVansFailure.unexpected;
  }
}

// Same mapping the contracts call had when client_vans read it with Dio.
ClientVansFailure clientVansFailureOfContracts(ContractFailure failure) {
  return switch (failure) {
    ContractFailure.forbidden => ClientVansFailure.unauthenticated,
    ContractFailure.unexpected => ClientVansFailure.unexpected,
    _ => ClientVansFailure.network,
  };
}
