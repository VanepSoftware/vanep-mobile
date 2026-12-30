import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../../contracts/contracts_fixtures.dart';

// A Wednesday, before the trips of the day.
final testVansNow = DateTime(2026, 10, 7, 5);

ClientVan testVan({
  String token = 'link-1',
  String driverName = 'Carlos Souza',
  String? phone = '(11) 98765-4321',
  ContractStatus? status = ContractStatus.active,
  TestContractVehicle? vehicle = const TestContractVehicle(),
  List<TestContractItem>? passengers,
  TestContractSignature? signature,
  ContractDocumentAvailability document = ContractDocumentAvailability.ready,
  DateTime? startsOn,
  DateTime? endsOn,
  DateTime? closedAt,
  bool hasOpenNegotiation = false,
}) {
  return ClientVan(
    token: token,
    driver: ClientVanDriver(
      token: 'driver-of-$token',
      name: driverName,
      phone: phone,
    ),
    contract: TestContract(
      token: 'contract-of-$token',
      status: status,
      driverName: driverName,
      vehicle: vehicle,
      items: passengers ?? [testPassenger('Ana'), testPassenger('Pedro')],
      startsOn: startsOn ?? DateTime(2026, 2),
      endsOn: endsOn ?? DateTime(2026, 12, 17),
      closedAt: closedAt,
      installments: 11,
      installmentAmountCents: 54000,
      totalAmountCents: 594000,
      dueDay: 10,
      signature: signature,
      document: TestContractDocumentInfo(availability: document),
    ),
    hasOpenNegotiation: hasOpenNegotiation,
  );
}

ClientVan testVanAwaitingYou({
  String token = 'link-2',
  String driverName = 'Rita Moraes',
  DateTime? deadlineAt,
}) {
  return testVan(
    token: token,
    driverName: driverName,
    status: ContractStatus.awaitingSignatures,
    passengers: [testPassenger('Júlia', schoolName: 'Escola Aurora')],
    signature: TestContractSignature(
      deadlineAt: deadlineAt ?? DateTime(2026, 10, 8, 15, 10),
    ),
  );
}

ClientVan testVanWithEmailProblem({String token = 'link-email'}) {
  return testVan(
    token: token,
    driverName: 'Rita Moraes',
    status: ContractStatus.awaitingSignatures,
    signature: const TestContractSignature(
      status: SignatureStatus.sendFailed,
      sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
    ),
  );
}

ClientVan testNegotiatingVan({String token = 'link-negotiation'}) {
  return ClientVan(
    token: token,
    driver: const ClientVanDriver(token: 'driver-rita', name: 'Rita Moraes'),
    hasOpenNegotiation: true,
  );
}

final testClientVan = testVan(token: 'link-van-test-01');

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
