import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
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

class ClientVansRemoteDataSource implements ClientVansDataSource {
  const ClientVansRemoteDataSource({
    required this.dio,
    required this.environment,
    required this.findContractsOfLink,
  });

  final Dio dio;
  final Environment environment;
  final FindContractsOfLink findContractsOfLink;

  @override
  Future<List<ClientVan>> fetchMyVans() async {
    final response = await dio.get<List<dynamic>>(
      environment.clientDriversMeEndpoint,
    );
    final links = response.data ?? const [];

    if (links.isEmpty) {
      return const [];
    }

    final needsOpenRequestCheck = links.any((raw) {
      final link = raw as Map<String, dynamic>;
      final status = (link['status'] as String? ?? '').toUpperCase();
      return status == 'PENDING' || status == 'PENDENTE';
    });
    final openNegotiationKeys = needsOpenRequestCheck
        ? await _fetchOpenNegotiationKeys()
        : null;

    final vans = <ClientVan>[];

    for (final rawLink in links) {
      final link = rawLink as Map<String, dynamic>;
      final linkToken = link['token'] as String? ?? '';
      final driverToken = link['driverToken'] as String? ?? '';
      final driverName = link['driverName'] as String? ?? '';
      final linkStatus = link['status'] as String? ?? '';
      final normalizedLinkStatus = linkStatus.toUpperCase();

      final contract = selectVanContract(await contractsOfLink(linkToken));
      final dependents = [
        for (final item in contract?.items ?? const <ContractItem>[])
          clientVanDependentOf(item),
      ];

      if (!_shouldDisplayLink(
        normalizedLinkStatus: normalizedLinkStatus,
        linkToken: linkToken,
        driverToken: driverToken,
        contract: contract,
        openNegotiationKeys: openNegotiationKeys,
      )) {
        continue;
      }

      // 2. Fetch driver profile for vehicle & contact info
      final profileRes = await dio.get<Map<String, dynamic>>(
        environment.driverProfileEndpoint(driverToken),
      );
      final profileData = profileRes.data ?? const {};
      final driverPhone = profileData['phone'] as String?;
      final driverPhoto = profileData['photo'] as String?;
      final driverRating = (profileData['rating'] as num?)?.toDouble();

      final rawVehicles =
          (profileData['vehicles'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .toList();
      final vehicle = _parsePrimaryVehicle(rawVehicles);

      final driver = ClientVanDriver(
        token: driverToken,
        name: driverName.isNotEmpty ? driverName : 'Motorista',
        phone: driverPhone,
        photoUrl: driverPhoto,
        rating: driverRating,
      );

      vans.add(
        ClientVan(
          token: linkToken,
          status: linkStatus,
          driver: driver,
          vehicle: vehicle,
          contract: contract,
          dependents: dependents,
        ),
      );
    }

    return vans;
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

  Future<List<Contract>> contractsOfLink(String linkToken) async {
    return switch (await findContractsOfLink(linkToken)) {
      Ok(:final value) => value,
      Err(:final error) => throw ContractsOfLinkUnavailable(error),
    };
  }

  ClientVanVehicle? _parsePrimaryVehicle(
    List<Map<String, dynamic>> rawVehicles,
  ) {
    if (rawVehicles.isEmpty) return null;
    final v = rawVehicles.first;
    final brand = (v['brand'] as String? ?? '').trim();
    final model = (v['model'] as String? ?? '').trim();
    if (brand.isEmpty && model.isEmpty) return null;
    return ClientVanVehicle(
      token: v['token'] as String? ?? '',
      brand: brand,
      model: model,
      manufactureYear: (v['manufactureYear'] as num?)?.toInt(),
      color: (v['color'] as String?)?.trim().isEmpty == true
          ? null
          : v['color'] as String?,
      capacity: (v['capacity'] as num?)?.toInt(),
      plate: v['plate'] as String?,
      photoFrontUrl: v['photoFront'] as String?,
      photoSideUrl: v['photoSide'] as String?,
    );
  }

  Future<Set<String>> _fetchOpenNegotiationKeys() async {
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

  bool _shouldDisplayLink({
    required String normalizedLinkStatus,
    required String linkToken,
    required String driverToken,
    required Contract? contract,
    required Set<String>? openNegotiationKeys,
  }) {
    if (normalizedLinkStatus == 'ACTIVE' || normalizedLinkStatus == 'ATIVA') {
      return true;
    }
    if (contract != null && isContractInProgress(contract)) {
      return true;
    }
    if (normalizedLinkStatus != 'PENDING' &&
        normalizedLinkStatus != 'PENDENTE') {
      return false;
    }
    if (contract != null) {
      // Has only a closed/cancelled contract and no active status.
      return false;
    }
    if (openNegotiationKeys == null) return false;
    return openNegotiationKeys.contains(linkToken) ||
        openNegotiationKeys.contains(driverToken);
  }
}

ClientVanDependent clientVanDependentOf(ContractItem item) {
  String? pickupTime;
  String? returnTime;
  SchoolShift? shift;
  for (final slot in item.slots) {
    shift ??= SchoolShift.fromApi(slot.shift.apiName);
    switch (slot.leg) {
      case RouteLeg.outbound:
        pickupTime = formatClockTime(slot.pickupTime);
      case RouteLeg.homebound:
        returnTime = formatClockTime(slot.pickupTime);
    }
  }
  return ClientVanDependent(
    token: item.dependentToken,
    name: item.dependentName,
    schoolName: item.schoolName,
    pickupAddress: [
      item.pickupStreet,
      item.pickupNumber ?? '',
      item.pickupNeighborhood ?? '',
    ].where((part) => part.isNotEmpty).join(', '),
    shift: shift,
    pickupTime: pickupTime,
    returnTime: returnTime,
  );
}
