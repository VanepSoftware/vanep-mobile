import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_remote_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/failures/client_vans_failure.dart';
import 'package:vanep_mobile/modules/client_vans/domain/repositories/client_vans_repository.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';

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
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        return const Err(ClientVansFailure.unauthenticated);
      }
      return const Err(ClientVansFailure.network);
    } catch (_) {
      return const Err(ClientVansFailure.unexpected);
    }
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
