import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';

import '../../contracts/contracts_fixtures.dart';

final testClientVan = ClientVan(
  token: 'link-van-test-01',
  status: 'ACTIVE',
  driver: const ClientVanDriver(
    token: 'driver-test-01',
    name: 'Carlos Alberto Silva',
    phone: '(11) 98765-4321',
    rating: 4.9,
  ),
  vehicle: const ClientVanVehicle(
    token: 'veh-test-01',
    brand: 'Mercedes-Benz',
    model: 'Sprinter 415 CDI',
    manufactureYear: 2022,
    color: 'Branca',
    capacity: 15,
    plate: 'ABC-4E21',
  ),
  contract: TestContract(
    startsOn: DateTime(2026, 2, 1),
    endsOn: DateTime(2026, 12, 20),
    totalAmountCents: 420000,
    installments: 12,
    installmentAmountCents: 35000,
    dueDay: 5,
    driverName: 'Carlos Alberto Silva',
    items: const [TestContractItem(schoolName: 'Colégio Santo Agostinho')],
  ),
  dependents: const [
    ClientVanDependent(
      token: 'dep-test-01',
      name: 'Lucas Silva',
      schoolName: 'Colégio Santo Agostinho',
      pickupAddress: 'Rua das Flores, 123 - Jardins',
      shift: SchoolShift.morning,
      pickupTime: '06:40',
      returnTime: '12:10',
      weekdays: ['Seg', 'Ter', 'Qua', 'Qui', 'Sex'],
    ),
  ],
);

const testContractCredentials = ContractCredentials(
  driverRequirements: [
    CredentialStatus(
      requirement: CredentialRequirement.driverLicense,
      state: CredentialState.valid,
    ),
    CredentialStatus(
      requirement: CredentialRequirement.criminalRecord,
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
);
