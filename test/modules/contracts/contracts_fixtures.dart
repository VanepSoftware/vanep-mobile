import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

class TestContractItem implements ContractItem {
  const TestContractItem({
    this.dependentToken = 'dep-test-01',
    this.dependentName = 'Lucas Silva',
    this.schoolName = 'Colégio Santo Agostinho',
    this.pickupStreet = 'Rua das Flores',
    this.pickupNumber = '123',
    this.pickupComplement,
    this.pickupNeighborhood = 'Jardins',
    this.pickupCityName = 'São Paulo',
    this.pickupZipCode,
    this.slots = const [],
  });

  @override
  final String dependentToken;
  @override
  final String dependentName;
  @override
  final String schoolName;
  @override
  final String pickupStreet;
  @override
  final String? pickupNumber;
  @override
  final String? pickupComplement;
  @override
  final String? pickupNeighborhood;
  @override
  final String pickupCityName;
  @override
  final String? pickupZipCode;
  @override
  final List<ScheduleSlot> slots;
}

class TestContract implements Contract {
  TestContract({
    this.token = 'contract-test-01',
    this.status = ContractStatus.active,
    this.clientName = 'Fernanda Dias',
    this.driverName = 'Carlos Alberto Silva',
    this.vehicleToken,
    DateTime? startsOn,
    DateTime? endsOn,
    this.totalAmountCents = 420000,
    this.installments = 12,
    this.installmentAmountCents = 35000,
    this.lastInstallmentAmountCents = 35000,
    this.dueDay = 5,
    this.items = const [],
    this.document,
  }) : startsOn = startsOn ?? DateTime(2026, 2),
       endsOn = endsOn ?? DateTime(2026, 12, 20);

  @override
  final String token;
  @override
  final ContractStatus? status;
  @override
  final String clientName;
  @override
  final String driverName;
  @override
  final String? vehicleToken;
  @override
  final DateTime startsOn;
  @override
  final DateTime endsOn;
  @override
  final int totalAmountCents;
  @override
  final int installments;
  @override
  final int installmentAmountCents;
  @override
  final int lastInstallmentAmountCents;
  @override
  final int dueDay;
  @override
  final List<ContractItem> items;
  @override
  final ContractDocumentInfo? document;
}
