import 'package:equatable/equatable.dart';

/// What the guardian may check about the driver and the van of a contract.
enum CredentialRequirement {
  driverLicense('DRIVER_LICENSE'),
  schoolDriverCourse('SCHOOL_DRIVER_COURSE'),
  criminalRecord('CRIMINAL_RECORD'),
  vehicleRegistration('VEHICLE_REGISTRATION'),
  vehicleInspection('VEHICLE_INSPECTION'),
  schoolVehicleAuthorization('SCHOOL_VEHICLE_AUTHORIZATION'),
  municipalAuthorization('MUNICIPAL_AUTHORIZATION');

  const CredentialRequirement(this.apiName);

  final String apiName;

  static CredentialRequirement? fromApi(String? value) {
    for (final requirement in values) {
      if (requirement.apiName == value) return requirement;
    }
    return null;
  }
}

enum CredentialState {
  valid('VALID'),
  expired('EXPIRED'),
  missing('MISSING');

  const CredentialState(this.apiName);

  final String apiName;

  static CredentialState fromApi(String? value) {
    for (final state in values) {
      if (state.apiName == value) return state;
    }
    return missing;
  }
}

class CredentialStatus extends Equatable {
  const CredentialStatus({required this.requirement, required this.state});

  final CredentialRequirement requirement;
  final CredentialState state;

  @override
  List<Object?> get props => [requirement, state];
}

class ContractCredentials extends Equatable {
  const ContractCredentials({
    required this.driverRequirements,
    required this.vehicleRequirements,
  });

  final List<CredentialStatus> driverRequirements;
  final List<CredentialStatus> vehicleRequirements;

  @override
  List<Object?> get props => [driverRequirements, vehicleRequirements];
}
