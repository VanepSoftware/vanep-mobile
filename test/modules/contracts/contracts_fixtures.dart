import 'package:vanep_mobile/core/data/schedule_slot_dto.dart';
import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

class TestContractItem implements ContractItem {
  const TestContractItem({
    this.token = 'item-test-01',
    this.dependentToken = 'dep-test-01',
    this.dependentName = 'Lucas Silva',
    this.dependentAge,
    this.schoolName = 'Colégio Santo Agostinho',
    this.schoolAddress,
    this.pickupStreet = 'Rua das Flores',
    this.pickupNumber = '123',
    this.pickupComplement,
    this.pickupNeighborhood = 'Jardins',
    this.pickupCityName = 'São Paulo',
    this.pickupStateUf,
    this.pickupZipCode,
    this.slots = const [],
  });

  @override
  final String token;
  @override
  final String dependentToken;
  @override
  final String dependentName;
  @override
  final int? dependentAge;
  @override
  final String schoolName;
  @override
  final PostalAddress? schoolAddress;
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
  final String? pickupStateUf;
  @override
  final String? pickupZipCode;
  @override
  final List<ScheduleSlot> slots;
}

class TestContractVehicle implements ContractVehicle {
  const TestContractVehicle({
    this.plate = 'SDF4E21',
    this.brand = 'Mercedes-Benz',
    this.model = 'Sprinter 415',
    this.color = 'Branca',
    this.photoFrontUrl,
    this.photoSideUrl,
  });

  @override
  final String plate;
  @override
  final String brand;
  @override
  final String model;
  @override
  final String color;
  @override
  final String? photoFrontUrl;
  @override
  final String? photoSideUrl;
}

class TestContract implements Contract {
  TestContract({
    this.token = 'contract-test-01',
    this.status = ContractStatus.active,
    this.clientName = 'Fernanda Dias',
    this.driverName = 'Carlos Alberto Silva',
    this.driverDisplayName = 'Trans Vans',
    this.driverToken = 'driver-test-01',
    this.vehicleToken,
    this.vehicle,
    DateTime? startsOn,
    DateTime? endsOn,
    this.totalAmountCents = 420000,
    this.installments = 12,
    this.installmentAmountCents = 35000,
    this.lastInstallmentAmountCents = 35000,
    this.dueDay = 5,
    this.items = const [],
    this.driverWaitToleranceMinutes,
    this.document = const TestContractDocumentInfo(),
    this.signature,
    this.closedAt,
    DateTime? createdAt,
  }) : startsOn = startsOn ?? DateTime(2026, 2),
       endsOn = endsOn ?? DateTime(2026, 12, 20),
       createdAt = createdAt ?? DateTime.utc(2026, 12, 1, 13, 12);

  @override
  final String token;
  @override
  final ContractStatus? status;
  @override
  final String clientName;
  @override
  final String driverName;
  @override
  final String driverDisplayName;
  @override
  final String driverToken;
  @override
  final String? vehicleToken;
  @override
  final ContractVehicle? vehicle;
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
  final int? driverWaitToleranceMinutes;
  @override
  final ContractDocumentInfo? document;
  @override
  final ContractSignature? signature;
  @override
  final DateTime? closedAt;
  @override
  final DateTime createdAt;
}

class TestContractSignature implements ContractSignature {
  const TestContractSignature({
    this.status = SignatureStatus.awaitingClient,
    this.sendFailureCode,
    this.sentAt,
    this.clientSignedAt,
    this.driverSignedAt,
    this.deadlineAt,
    this.signedPdfSha256,
    this.cancelReason,
    this.refusalReason,
  });

  @override
  final SignatureStatus? status;
  @override
  final SignatureSendFailureCode? sendFailureCode;
  @override
  final DateTime? sentAt;
  @override
  final DateTime? clientSignedAt;
  @override
  final DateTime? driverSignedAt;
  @override
  final DateTime? deadlineAt;
  @override
  final String? signedPdfSha256;
  @override
  final ContractCancelReason? cancelReason;
  @override
  final ContractRefusalReason? refusalReason;
}

class TestContractSummaryVehicle implements ContractSummaryVehicle {
  const TestContractSummaryVehicle({
    this.plate = 'QJK2D87',
    this.model = 'Master',
  });

  @override
  final String plate;
  @override
  final String model;
}

class TestContractClause implements ContractClause {
  const TestContractClause({
    this.key = ContractClauseKey.installments,
    this.title = 'Parcelas',
    this.text = 'As parcelas dividem o preço de todo o período.',
  });

  @override
  final ContractClauseKey key;
  @override
  final String title;
  @override
  final String text;
}

class TestContractSummary implements ContractSummary {
  TestContractSummary({
    this.driverName = 'João Pedro Lima',
    this.vehicle = const TestContractSummaryVehicle(),
    this.items = const [],
    DateTime? startsOn,
    DateTime? endsOn,
    this.totalAmountCents = 360000,
    this.installments = 12,
    this.installmentAmountCents = 30000,
    this.lastInstallmentAmountCents = 30000,
    this.dueDay = 10,
    this.enrollmentFeeCents,
    this.clauses = const [TestContractClause()],
  }) : startsOn = startsOn ?? DateTime(2027, 2),
       endsOn = endsOn ?? DateTime(2027, 12, 17);

  @override
  final String driverName;
  @override
  final ContractSummaryVehicle? vehicle;
  @override
  final List<ContractSummaryItem> items;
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
  final int? enrollmentFeeCents;
  @override
  final List<ContractClause> clauses;
}

class TestContractDocumentInfo implements ContractDocumentInfo {
  const TestContractDocumentInfo({
    this.availability = ContractDocumentAvailability.ready,
    this.templateVersion = 1,
    this.pdfSha256 = 'abc',
    DateTime? generatedAt,
  }) : customGeneratedAt = generatedAt;

  const TestContractDocumentInfo.pending()
    : this(availability: ContractDocumentAvailability.pending, pdfSha256: null);

  const TestContractDocumentInfo.failed()
    : this(availability: ContractDocumentAvailability.failed, pdfSha256: null);

  @override
  final ContractDocumentAvailability availability;
  @override
  final int templateVersion;
  @override
  final String? pdfSha256;
  final DateTime? customGeneratedAt;

  @override
  DateTime get generatedAt => customGeneratedAt ?? DateTime.utc(2026, 11, 28);
}

class TestContractListItem implements ContractListItem {
  TestContractListItem({
    this.token = 'contract-1',
    this.status = ContractStatus.active,
    this.clientName = 'Carla Mendes',
    this.driverName = 'João Pedro',
    this.dependentNames = const ['Ana Mendes'],
    DateTime? startsOn,
    DateTime? endsOn,
    this.signatureStatus,
    this.signatureDeadlineAt,
    this.cancelReason,
    this.closedAt,
  }) : startsOn = startsOn ?? DateTime(2027, 2),
       endsOn = endsOn ?? DateTime(2027, 12, 17);

  @override
  final String token;
  @override
  final ContractStatus status;
  @override
  final String clientName;
  @override
  final String driverName;
  @override
  final List<String> dependentNames;
  @override
  final DateTime startsOn;
  @override
  final DateTime endsOn;
  @override
  final SignatureStatus? signatureStatus;
  @override
  final DateTime? signatureDeadlineAt;
  @override
  final ContractCancelReason? cancelReason;
  @override
  final DateTime? closedAt;
}

List<ScheduleSlotDto> testSlots({
  List<Weekday> weekdays = weekdaysMondayToFriday,
  ClockTime? outbound = const ClockTime(hour: 6, minute: 40),
  ClockTime? homebound = const ClockTime(hour: 12, minute: 25),
  OperationShift shift = OperationShift.morning,
}) {
  return [
    for (final weekday in weekdays) ...[
      if (outbound != null)
        ScheduleSlotDto(
          weekday: weekday,
          leg: RouteLeg.outbound,
          shift: shift,
          pickupTime: outbound,
        ),
      if (homebound != null)
        ScheduleSlotDto(
          weekday: weekday,
          leg: RouteLeg.homebound,
          shift: shift,
          pickupTime: homebound,
        ),
    ],
  ];
}

TestContractItem testPassenger(
  String name, {
  String schoolName = 'Colégio Delta',
  List<ScheduleSlotDto>? slots,
}) {
  return TestContractItem(
    token: 'item-$name',
    dependentToken: 'dep-$name',
    dependentName: '$name Souza',
    schoolName: schoolName,
    slots: slots ?? testSlots(),
  );
}
