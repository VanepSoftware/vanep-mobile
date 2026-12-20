import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';

ContractCredentials readContractCredentials(Map<String, dynamic> json) {
  return ContractCredentials(
    driverRequirements: _readStatuses(json['driverRequirements']),
    vehicleRequirements: _readStatuses(json['vehicleRequirements']),
  );
}

// A requirement this version does not know is left out, not guessed.
List<CredentialStatus> _readStatuses(Object? raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw.whereType<Map<String, dynamic>>())
      if (CredentialRequirement.fromApi(item['requirement'] as String?)
          case final requirement?)
        CredentialStatus(
          requirement: requirement,
          state: CredentialState.fromApi(item['state'] as String?),
        ),
  ];
}
