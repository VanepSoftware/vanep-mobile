import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/client_vans_datasource.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/contract_credentials_payload.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/usecases/find_contracts_of_link.dart';
import 'package:vanep_mobile/modules/negotiations/data/datasources/negotiation_payloads.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';

class ContractsOfLinkUnavailable implements Exception {
  const ContractsOfLinkUnavailable(this.failure);

  final ContractFailure failure;
}

typedef ClientDriverLink = ({
  String token,
  String driverToken,
  String driverName,
  bool isBlocked,
});

class ClientVansRemoteDataSource implements ClientVansDataSource {
  const ClientVansRemoteDataSource({
    required this.dio,
    required this.environment,
    required this.findContractsOfLink,
    this.clock = DateTime.now,
  });

  final Dio dio;
  final Environment environment;
  final FindContractsOfLink findContractsOfLink;
  final DateTime Function() clock;

  @override
  Future<List<ClientVan>> fetchMyVans() async {
    final links = await fetchLinks();
    if (links.isEmpty) return const [];

    final today = clock();
    final contracts = await Future.wait([
      for (final link in links) fetchVanContract(link.token, today),
    ]);
    final mayHaveNegotiation = [
      for (final (index, link) in links.indexed)
        !link.isBlocked && !isInProgress(contracts[index]),
    ];
    final negotiationKeys = mayHaveNegotiation.contains(true)
        ? await fetchOpenNegotiationKeys()
        : const <String>{};

    final vans = <Future<ClientVan>>[];
    for (final (index, link) in links.indexed) {
      final contract = contracts[index];
      if (link.isBlocked && !isInProgress(contract)) continue;
      final hasOpenNegotiation =
          mayHaveNegotiation[index] &&
          (negotiationKeys.contains(link.token) ||
              negotiationKeys.contains(link.driverToken));
      if (contract == null && !hasOpenNegotiation) continue;
      vans.add(
        fetchVan(
          link,
          contract: contract,
          hasOpenNegotiation: hasOpenNegotiation,
        ),
      );
    }
    return Future.wait(vans);
  }

  @override
  Future<ContractCredentials> fetchContractCredentials(
    String contractToken,
  ) async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.contractCredentialsEndpoint(contractToken),
    );
    return readContractCredentials(response.data ?? const {});
  }

  Future<List<ClientDriverLink>> fetchLinks() async {
    final response = await dio.get<List<dynamic>>(
      environment.clientDriversMeEndpoint,
    );
    return [
      for (final link
          in (response.data ?? const []).whereType<Map<String, dynamic>>())
        (
          token: link['token'] as String? ?? '',
          driverToken: link['driverToken'] as String? ?? '',
          driverName: link['driverName'] as String? ?? '',
          isBlocked: link['status'] == 'BLOCKED',
        ),
    ];
  }

  Future<Contract?> fetchVanContract(String linkToken, DateTime today) async {
    return switch (await findContractsOfLink(linkToken)) {
      Ok(:final value) => selectVanContract(value, today: today),
      Err(:final error) => throw ContractsOfLinkUnavailable(error),
    };
  }

  bool isInProgress(Contract? contract) =>
      contract != null && isContractInProgress(contract);

  Future<ClientVan> fetchVan(
    ClientDriverLink link, {
    required Contract? contract,
    required bool hasOpenNegotiation,
  }) async {
    return ClientVan(
      token: link.token,
      driver: await fetchDriver(link),
      contract: contract,
      hasOpenNegotiation: hasOpenNegotiation,
    );
  }

  // A driver who left Vanep has no profile anymore, and that cannot take the
  // other vans of the family off the screen.
  Future<ClientVanDriver> fetchDriver(ClientDriverLink link) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        environment.driverProfileEndpoint(link.driverToken),
      );
      return ClientVanDriver(
        token: link.driverToken,
        name: link.driverName,
        phone: response.data?['phone'] as String?,
        photoUrl: response.data?['photo'] as String?,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
      return ClientVanDriver(token: link.driverToken, name: link.driverName);
    }
  }

  Future<Set<String>> fetchOpenNegotiationKeys() async {
    final response = await dio.get<Map<String, dynamic>>(
      environment.clientServiceRequestsEndpoint,
      queryParameters: {
        ...listQuery(statuses: openServiceRequestStatuses, page: 0),
        'size': 50,
      },
    );
    final content = response.data?['content'];
    if (content is! List) return const {};
    final openNames = {
      for (final status in openServiceRequestStatuses) status.apiName,
    };
    final keys = <String>{};
    for (final item in content.whereType<Map<String, dynamic>>()) {
      final rawStatus = (item['status'] as String?)?.toUpperCase();
      if (rawStatus != null && !openNames.contains(rawStatus)) continue;
      final linkToken = item['clientDriverToken'] as String?;
      final driverToken = item['driverToken'] as String?;
      if (linkToken != null && linkToken.isNotEmpty) keys.add(linkToken);
      if (driverToken != null && driverToken.isNotEmpty) {
        keys.add(driverToken);
      }
    }
    return keys;
  }
}
