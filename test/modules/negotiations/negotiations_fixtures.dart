import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_contract.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/domain/postal_address.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/pending_credential.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_summary.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';

final requestCreatedAt = DateTime.utc(2026, 10, 1, 12);

class TestRequestedDay implements RequestedDay {
  const TestRequestedDay({
    required this.weekday,
    this.schoolShift = SchoolShift.afternoon,
    this.needsOutbound = true,
    this.needsReturn = true,
  });

  @override
  final Weekday weekday;

  @override
  final SchoolShift? schoolShift;

  @override
  final bool needsOutbound;

  @override
  final bool needsReturn;
}

List<TestRequestedDay> roundTripOn(List<Weekday> weekdays) => [
  for (final weekday in weekdays) TestRequestedDay(weekday: weekday),
];

class TestDriverRequestItem implements DriverRequestItem {
  TestDriverRequestItem({
    this.dependentToken = 'dep-theo',
    this.dependentFirstName = 'Theo',
    this.dependentAge = 9,
    this.schoolName = 'Colégio Delta',
    this.pickupCityName = 'Brasília',
    this.pickupStateUf = 'DF',
    this.pickupNeighborhood = 'Taguatinga',
    this.schoolAddress,
    List<RequestedDay>? days,
  }) : days = days ?? roundTripOn(weekdaysMondayToFriday);

  @override
  final String dependentToken;

  @override
  final String dependentFirstName;

  @override
  final int? dependentAge;

  @override
  final PostalAddress? schoolAddress;

  @override
  final String? schoolName;

  @override
  final String? pickupCityName;

  @override
  final String? pickupStateUf;

  @override
  final String? pickupNeighborhood;

  @override
  final List<RequestedDay> days;
}

class TestProposalContract implements ProposalContract {
  const TestProposalContract({
    this.token = 'contract-1',
    this.status = ContractStatus.awaitingSignatures,
    this.cancelReason,
  });

  @override
  final String token;

  @override
  final ContractStatus status;

  @override
  final ContractCancelReason? cancelReason;
}

class TestProposalSummary implements ProposalSummary {
  TestProposalSummary({
    this.token = 'proposal-v1',
    this.version = 1,
    this.status = ProposalStatus.sent,
    this.totalAmountCents = 408000,
    this.installments = 12,
    this.installmentAmountCents = 34000,
    this.lastInstallmentCents,
    DateTime? validUntil,
    DateTime? startsOn,
    this.pendingAdjustments = const [],
    this.keptAt,
    this.awaitingCredentials = false,
    this.pendingCredentials,
    this.contract,
  }) : validUntil = validUntil ?? DateTime.utc(2026, 10, 9),
       startsOn = startsOn ?? DateTime(2027, 2, 1);

  @override
  final String token;

  @override
  final int version;

  @override
  final ProposalStatus status;

  @override
  final int totalAmountCents;

  @override
  final int installments;

  @override
  final int installmentAmountCents;

  final int? lastInstallmentCents;

  @override
  int get lastInstallmentAmountCents =>
      lastInstallmentCents ?? installmentAmountCents;

  @override
  final DateTime validUntil;

  @override
  final DateTime startsOn;

  @override
  final List<ProposalAdjustment> pendingAdjustments;

  @override
  final DateTime? keptAt;

  @override
  final bool awaitingCredentials;

  @override
  final List<PendingCredential>? pendingCredentials;

  @override
  final ProposalContract? contract;
}

class TestDriverServiceRequest implements DriverServiceRequest {
  TestDriverServiceRequest({
    this.token = 'request-1',
    this.clientDriverToken = 'link-1',
    this.conversationToken = 'conversation-1',
    this.status = ServiceRequestStatus.open,
    DateTime? desiredStartDate,
    this.notes,
    this.declineReason,
    this.declineNote,
    this.withdrawalReason,
    DateTime? expiresAt,
    this.currentProposal,
    this.clientFirstName = 'Maria',
    this.openedAt,
    List<DriverRequestItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : desiredStartDate = desiredStartDate ?? DateTime(2027, 2, 1),
       expiresAt = expiresAt ?? DateTime.utc(2026, 10, 4, 12),
       items = items ?? [TestDriverRequestItem()],
       createdAt = createdAt ?? requestCreatedAt,
       updatedAt = updatedAt ?? requestCreatedAt;

  @override
  final String token;

  @override
  final String clientDriverToken;

  @override
  final String? conversationToken;

  @override
  final ServiceRequestStatus status;

  @override
  final DateTime desiredStartDate;

  @override
  final String? notes;

  @override
  final RequestDeclineReason? declineReason;

  @override
  final String? declineNote;

  @override
  final ServiceRequestWithdrawalReason? withdrawalReason;

  @override
  final DateTime expiresAt;

  @override
  final ProposalSummary? currentProposal;

  @override
  final String clientFirstName;

  @override
  final DateTime? openedAt;

  @override
  final List<DriverRequestItem> items;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;
}

class TestClientRequestItem implements ClientRequestItem {
  TestClientRequestItem({
    this.dependentToken = 'dep-theo',
    this.dependentName = 'Theo Souza',
    this.dependentBirthDate = '2017-03-22',
    this.schoolName = 'Colégio Delta',
    this.pickupCityName = 'Brasília',
    this.pickupStateUf = 'DF',
    this.pickupNeighborhood = 'Taguatinga',
    List<RequestedDay>? days,
  }) : days = days ?? roundTripOn(weekdaysMondayToFriday);

  @override
  final String dependentToken;

  @override
  final String dependentName;

  @override
  final String? dependentBirthDate;

  @override
  final String? schoolName;

  @override
  final String? pickupCityName;

  @override
  final String? pickupStateUf;

  @override
  final String? pickupNeighborhood;

  @override
  final List<RequestedDay> days;
}

class TestClientServiceRequest implements ClientServiceRequest {
  TestClientServiceRequest({
    this.token = 'request-1',
    this.clientDriverToken = 'link-1',
    this.conversationToken = 'conversation-1',
    this.status = ServiceRequestStatus.open,
    DateTime? desiredStartDate,
    this.notes,
    this.declineReason,
    this.declineNote,
    this.withdrawalReason,
    DateTime? expiresAt,
    this.currentProposal,
    this.driverToken = 'driver-carlos',
    this.driverName = 'Carlos Souza',
    this.driverRating = 4.8,
    List<ClientRequestItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : desiredStartDate = desiredStartDate ?? DateTime(2027, 2, 1),
       expiresAt = expiresAt ?? DateTime.utc(2026, 10, 4, 12),
       items = items ?? [TestClientRequestItem()],
       createdAt = createdAt ?? requestCreatedAt,
       updatedAt = updatedAt ?? requestCreatedAt;

  @override
  final String token;

  @override
  final String clientDriverToken;

  @override
  final String? conversationToken;

  @override
  final ServiceRequestStatus status;

  @override
  final DateTime desiredStartDate;

  @override
  final String? notes;

  @override
  final RequestDeclineReason? declineReason;

  @override
  final String? declineNote;

  @override
  final ServiceRequestWithdrawalReason? withdrawalReason;

  @override
  final DateTime expiresAt;

  @override
  final ProposalSummary? currentProposal;

  @override
  final String driverToken;

  @override
  final String driverName;

  @override
  final double? driverRating;

  @override
  final List<ClientRequestItem> items;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;
}

class TestScheduleSlot implements ScheduleSlot {
  const TestScheduleSlot({
    required this.weekday,
    required this.leg,
    this.shift = OperationShift.afternoon,
    this.pickupTime = const ClockTime(hour: 12, minute: 5),
  });

  @override
  final Weekday weekday;

  @override
  final RouteLeg leg;

  @override
  final OperationShift shift;

  @override
  final ClockTime pickupTime;
}

List<TestScheduleSlot> roundTripSlotsOn(List<Weekday> weekdays) => [
  for (final weekday in weekdays) ...[
    TestScheduleSlot(weekday: weekday, leg: RouteLeg.outbound),
    TestScheduleSlot(
      weekday: weekday,
      leg: RouteLeg.homebound,
      pickupTime: const ClockTime(hour: 18, minute: 0),
    ),
  ],
];

class TestProposalItem implements ProposalItem {
  TestProposalItem({
    this.dependentToken = 'dep-theo',
    this.dependentName,
    this.dependentFirstName = 'Theo',
    this.dependentAge,
    this.schoolName,
    this.schoolAddress,
    this.pickupNeighborhood,
    this.pickupCityName,
    this.pickupStateUf,
    this.pickupAddress,
    List<ScheduleSlot>? slots,
  }) : slots = slots ?? roundTripSlotsOn(weekdaysMondayToFriday);

  @override
  final String dependentToken;

  @override
  final String? dependentName;

  @override
  final String dependentFirstName;

  @override
  final int? dependentAge;

  @override
  final String? schoolName;

  @override
  final PostalAddress? schoolAddress;

  @override
  final String? pickupNeighborhood;

  @override
  final String? pickupCityName;

  @override
  final String? pickupStateUf;

  @override
  final PostalAddress? pickupAddress;

  @override
  final List<ScheduleSlot> slots;
}

class TestProposalVehicle implements ProposalVehicle {
  const TestProposalVehicle({
    this.token = 'van-master',
    this.plate = 'JKL1A23',
    this.brand = 'Renault',
    this.model = 'Master',
    this.manufactureYear = 2019,
    this.color = 'Branca',
    this.capacity = 15,
  });

  @override
  final String? token;

  @override
  final String plate;

  @override
  final String brand;

  @override
  final String model;

  @override
  final int manufactureYear;

  @override
  final String color;

  @override
  final int capacity;
}

class TestProposalAdjustment implements ProposalAdjustment {
  const TestProposalAdjustment({
    required this.createdAt,
    this.suggestion = const PriceSuggestion(installmentAmountCents: 29000),
    this.note,
    this.answeredAt,
  });

  @override
  final DateTime? answeredAt;

  @override
  final ProposalAdjustmentSuggestion? suggestion;

  @override
  final String? note;

  @override
  final DateTime createdAt;
}

final pendingPriceAdjustment = TestProposalAdjustment(
  createdAt: DateTime.utc(2026, 10, 2, 15),
);

class TestProposal implements Proposal {
  TestProposal({
    this.token = 'proposal-v1',
    this.serviceRequestToken = 'request-1',
    this.clientDriverToken = 'link-1',
    this.version = 1,
    this.status = ProposalStatus.sent,
    DateTime? validUntil,
    DateTime? startsOn,
    DateTime? endsOn,
    this.totalAmountCents = 408000,
    this.installments = 12,
    this.installmentAmountCents = 34000,
    this.lastInstallmentCents,
    this.dueDay = 10,
    this.enrollmentFeeCents,
    this.adjustmentPolicy = ProposalAdjustmentPolicy.ipcaAtRenewal,
    this.cancellationPolicy = ProposalCancellationPolicy.notice30DaysWithFee,
    this.vehicle = const TestProposalVehicle(),
    this.message,
    this.declineReason,
    this.declineNote,
    this.acceptedAt,
    this.contractToken,
    this.awaitingCredentials = false,
    this.pendingCredentials,
    List<ProposalItem>? items,
    this.adjustments = const [],
    this.driverWaitToleranceMinutes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : validUntil = validUntil ?? DateTime.utc(2026, 10, 9),
       startsOn = startsOn ?? DateTime(2027, 2, 1),
       endsOn = endsOn ?? DateTime(2027, 12, 17),
       items = items ?? [TestProposalItem()],
       createdAt = createdAt ?? DateTime.utc(2026, 10, 2, 9),
       updatedAt = updatedAt ?? createdAt ?? DateTime.utc(2026, 10, 2, 9);

  @override
  final String token;

  @override
  final String serviceRequestToken;

  @override
  final String clientDriverToken;

  @override
  final int version;

  @override
  final ProposalStatus status;

  @override
  final DateTime validUntil;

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

  final int? lastInstallmentCents;

  @override
  int get lastInstallmentAmountCents =>
      lastInstallmentCents ?? installmentAmountCents;

  @override
  final int dueDay;

  @override
  final int? enrollmentFeeCents;

  @override
  final ProposalAdjustmentPolicy adjustmentPolicy;

  @override
  final ProposalCancellationPolicy cancellationPolicy;

  @override
  final ProposalVehicle? vehicle;

  @override
  final String? message;

  @override
  final ProposalDeclineReason? declineReason;

  @override
  final String? declineNote;

  @override
  final DateTime? acceptedAt;

  @override
  final String? contractToken;

  @override
  final bool awaitingCredentials;

  @override
  final List<PendingCredential>? pendingCredentials;

  @override
  final List<ProposalItem> items;

  @override
  final List<ProposalAdjustment> adjustments;

  @override
  final int? driverWaitToleranceMinutes;

  @override
  final DateTime createdAt;

  @override
  final DateTime updatedAt;
}

class TestPendingCredential implements PendingCredential {
  const TestPendingCredential(this.requirement, {this.inReview = false});

  @override
  final DocumentType requirement;

  @override
  final bool inReview;
}
