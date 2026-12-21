import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_vans/data/datasources/contract_credentials_payload.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';

void main() {
  test('reads both groups and ignores any date sent', () {
    final credentials = readContractCredentials({
      'date': '2026-12-20',
      'driverRequirements': [
        {
          'requirement': 'DRIVER_LICENSE',
          'state': 'VALID',
          'validUntil': '2028-03-30',
        },
      ],
      'vehicleRequirements': [
        {
          'requirement': 'VEHICLE_INSPECTION',
          'state': 'EXPIRED',
          'expiredOn': '2026-10-16',
        },
        {'requirement': 'SCHOOL_VEHICLE_AUTHORIZATION', 'state': 'MISSING'},
      ],
    });

    expect(
      credentials,
      const ContractCredentials(
        driverRequirements: [
          CredentialStatus(
            requirement: CredentialRequirement.driverLicense,
            state: CredentialState.valid,
          ),
        ],
        vehicleRequirements: [
          CredentialStatus(
            requirement: CredentialRequirement.vehicleInspection,
            state: CredentialState.expired,
          ),
          CredentialStatus(
            requirement: CredentialRequirement.schoolVehicleAuthorization,
            state: CredentialState.missing,
          ),
        ],
      ),
    );
  });

  test('leaves out an unknown requirement and reads an unknown state as '
      'missing', () {
    final credentials = readContractCredentials({
      'driverRequirements': [
        {'requirement': 'SOMETHING_NEW', 'state': 'VALID'},
        {'requirement': 'CRIMINAL_RECORD', 'state': 'SOMETHING_NEW'},
      ],
    });

    expect(credentials.driverRequirements, const [
      CredentialStatus(
        requirement: CredentialRequirement.criminalRecord,
        state: CredentialState.missing,
      ),
    ]);
    expect(credentials.vehicleRequirements, isEmpty);
  });
}
