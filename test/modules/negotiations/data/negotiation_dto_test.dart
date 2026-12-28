import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/domain/school_shift.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/proposal_dto.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/service_request_dto.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_status.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_withdrawal_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal_adjustment.dart';

import '../../../core/data/postal_address_json_fixture.dart';
import '../negotiation_json_fixtures.dart';

void main() {
  group('the client view of a request', () {
    test('reads the request with the conversation and its dates', () {
      final request = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(),
      );

      expect(request.token, 'request-1');
      expect(request.conversationToken, 'conversation-1');
      expect(request.status, ServiceRequestStatus.answered);
      expect(request.driverName, 'Carlos Souza');
      expect(request.driverRating, 4.8);
      expect(request.desiredStartDate, DateTime(2027, 2, 1));
      expect(request.expiresAt, DateTime.utc(2026, 10, 4, 12));
      expect(request.updatedAt, DateTime.utc(2026, 10, 2, 9, 30));
      expect(request.notes, 'Theo sai às 12h.');
    });

    test('reads every student with the requested days and legs', () {
      final item = ClientServiceRequestDto.fromJson(clientServiceRequestJson())
          .items
          .single;

      expect(item.dependentName, 'Theo Souza');
      expect(item.dependentBirthDate, '2017-03-22');
      expect(item.pickupNeighborhood, 'Taguatinga');
      expect(item.days.last.weekday, Weekday.wednesday);
      expect(item.days.last.schoolShift, SchoolShift.afternoon);
      expect(item.days.last.needsOutbound, isTrue);
      expect(item.days.last.needsReturn, isFalse);
    });

    test('reads the current proposal in cents', () {
      final summary = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          currentProposal: proposalSummaryJson(
            pendingAdjustments: [adjustmentJson(note: 'Consegue?')],
          ),
        ),
      ).currentProposal!;

      expect(summary.version, 2);
      expect(summary.status, ProposalStatus.sent);
      expect(summary.totalAmountCents, 360000);
      expect(summary.installmentAmountCents, 30000);
      expect(summary.lastInstallmentAmountCents, 30000);
      expect(summary.startsOn, DateTime(2027, 2, 15));
      expect(summary.validUntil, DateTime.utc(2026, 10, 9, 12));
      expect(
        summary.pendingAdjustments.single.suggestion,
        const PriceSuggestion(installmentAmountCents: 29000),
      );
      expect(summary.pendingAdjustments.single.note, 'Consegue?');
    });

    test('reads the credential hold of the current proposal', () {
      final summary = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(currentProposal: proposalSummaryJson()),
      ).currentProposal!;
      final held = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          currentProposal: proposalSummaryJson(
            awaitingCredentials: true,
            pendingCredentials: driverPendingCredentialsJson(),
          ),
        ),
      ).currentProposal!;

      expect(summary.awaitingCredentials, isFalse);
      expect(summary.pendingCredentials, isNull);
      expect(held.awaitingCredentials, isTrue);
      expect(
        held.pendingCredentials!.map((credential) => credential.inReview),
        [true, false],
      );
    });

    test('reads the contract an accepted proposal generated', () {
      final summary = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          status: 'CONVERTED',
          currentProposal: proposalSummaryJson(
            contract: {
              'token': 'contract-1',
              'status': 'CANCELLED',
              'cancelReason': 'CONTRACTED_ELSEWHERE',
            },
          ),
        ),
      ).currentProposal!;
      final sent = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(currentProposal: proposalSummaryJson()),
      ).currentProposal!;

      expect(summary.contract!.token, 'contract-1');
      expect(summary.contract!.status, ContractStatus.cancelled);
      expect(
        summary.contract!.cancelReason,
        ContractCancelReason.contractedElsewhere,
      );
      expect(sent.contract, isNull);
    });

    test('a contract status this build does not know reads as no contract', () {
      final summary = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          status: 'CONVERTED',
          currentProposal: proposalSummaryJson(
            contract: {'token': 'contract-1', 'status': 'ARCHIVED'},
          ),
        ),
      ).currentProposal!;

      expect(summary.contract, isNull);
    });

    test('a request without a proposal or a rating reads them as absent', () {
      final request = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(status: 'OPEN', driverRating: null),
      );

      expect(request.currentProposal, isNull);
      expect(request.driverRating, isNull);
    });

    test('an unknown status is not read', () {
      expect(
        () => ClientServiceRequestDto.fromJson(
          clientServiceRequestJson(status: 'ARCHIVED'),
        ),
        throwsFormatException,
      );
    });

    test('reads why the driver declined, for the family and the driver', () {
      final forFamily = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          declineReason: 'NO_SEATS',
          declineNote: 'Lotou.',
        ),
      );
      final forDriver = DriverServiceRequestDto.fromJson(
        driverServiceRequestJson(
          declineReason: 'OUT_OF_ROUTE',
          declineNote: 'Não passo aí.',
        ),
      );

      expect(forFamily.declineReason, RequestDeclineReason.noSeats);
      expect(forFamily.declineNote, 'Lotou.');
      expect(forDriver.declineReason, RequestDeclineReason.outOfRoute);
      expect(forDriver.declineNote, 'Não passo aí.');
    });

    test('an unknown decline reason reads as absent and keeps the message', () {
      final request = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          declineReason: 'FUTURE_REASON',
          declineNote: 'Lotou.',
        ),
      );

      expect(request.declineReason, isNull);
      expect(request.declineNote, 'Lotou.');
    });

    test('reads withdrawalReason as optional and ignores unknown values', () {
      final contracted = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          status: 'WITHDRAWN',
          withdrawalReason: 'CONTRACTED_ELSEWHERE',
        ),
      );
      final absent = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(status: 'WITHDRAWN'),
      );
      final unknown = ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          status: 'WITHDRAWN',
          withdrawalReason: 'FUTURE_REASON',
        ),
      );

      expect(
        contracted.withdrawalReason,
        ServiceRequestWithdrawalReason.contractedElsewhere,
      );
      expect(absent.withdrawalReason, isNull);
      expect(unknown.withdrawalReason, isNull);
    });
  });

  test('the driver view reads the first name and age only', () {
    final request = DriverServiceRequestDto.fromJson(
      driverServiceRequestJson(),
    );

    expect(request.clientFirstName, 'Maria');
    expect(request.status, ServiceRequestStatus.open);
    expect(request.items.single.dependentFirstName, 'Theo');
    expect(request.items.single.dependentAge, 9);
    expect(request.notes, isNull);
    expect(request.withdrawalReason, isNull);
  });

  test('the driver view reads when the request was opened', () {
    final opened = DriverServiceRequestDto.fromJson(
      driverServiceRequestJson(openedAt: '2026-10-01T15:00:00Z'),
    );
    final isNew = DriverServiceRequestDto.fromJson(driverServiceRequestJson());

    expect(opened.openedAt, DateTime.utc(2026, 10, 1, 15));
    expect(isNew.openedAt, isNull);
  });

  test('the driver view reads withdrawalReason when present', () {
    final request = DriverServiceRequestDto.fromJson(
      driverServiceRequestJson(
        status: 'WITHDRAWN',
        withdrawalReason: 'CONTRACTED_ELSEWHERE',
      ),
    );

    expect(
      request.withdrawalReason,
      ServiceRequestWithdrawalReason.contractedElsewhere,
    );
  });

  group('a proposal', () {
    test('reads the terms in cents and the conditions', () {
      final proposal = ProposalDto.fromJson(proposalJson());

      expect(proposal.version, 2);
      expect(proposal.status, ProposalStatus.sent);
      expect(proposal.totalAmountCents, 100000);
      expect(proposal.installmentAmountCents, 33333);
      expect(proposal.lastInstallmentAmountCents, 33334);
      expect(proposal.enrollmentFeeCents, 15000);
      expect(proposal.dueDay, 10);
      expect(proposal.startsOn, DateTime(2027, 2, 15));
      expect(proposal.endsOn, DateTime(2027, 12, 17));
      expect(proposal.adjustmentPolicy, ProposalAdjustmentPolicy.ipcaAtRenewal);
      expect(
        proposal.cancellationPolicy,
        ProposalCancellationPolicy.notice30DaysWithFee,
      );
      expect(proposal.acceptedAt, isNull);
    });

    test('reads the slots with their time', () {
      final slots = ProposalDto.fromJson(proposalJson()).items.single.slots;

      expect(slots.first.leg, RouteLeg.outbound);
      expect(slots.first.shift, OperationShift.afternoon);
      expect(slots.first.pickupTime, const ClockTime(hour: 12, minute: 5));
      expect(slots.last.leg, RouteLeg.homebound);
      expect(slots.last.pickupTime, const ClockTime(hour: 18, minute: 0));
    });

    test('reads the van and the adjustments', () {
      final proposal = ProposalDto.fromJson(proposalJson());

      expect(proposal.vehicle?.token, 'van-master');
      expect(proposal.vehicle?.model, 'Master');
      expect(proposal.vehicle?.capacity, 15);
      expect(proposal.adjustments.single.field, ProposalAdjustmentField.price);
      expect(
        proposal.adjustments.single.suggestion,
        const PriceSuggestion(installmentAmountCents: 29000),
      );
      expect(
        proposal.adjustments.single.createdAt,
        DateTime.utc(2026, 10, 2, 15),
      );
      expect(
        proposal.adjustments.single.answeredAt,
        DateTime.utc(2026, 10, 2, 18, 30),
      );
    });

    test(
      'the driver view has no full name, and the client view no van token',
      () {
        final forDriver = ProposalDto.fromJson(
          proposalJson(dependentName: null),
        );
        final forClient = ProposalDto.fromJson(
          proposalJson(vehicleToken: null),
        );

        expect(forDriver.items.single.dependentName, isNull);
        expect(forDriver.items.single.dependentFirstName, 'Theo');
        expect(forClient.vehicle?.token, isNull);
      },
    );

    test('reads why the family declined', () {
      final proposal = ProposalDto.fromJson(
        proposalJson(declineReason: 'PRICE_TOO_HIGH', declineNote: 'Passou.'),
      );
      final unknown = ProposalDto.fromJson(
        proposalJson(declineReason: 'FUTURE_REASON'),
      );

      expect(proposal.declineReason, ProposalDeclineReason.priceTooHigh);
      expect(proposal.declineNote, 'Passou.');
      expect(unknown.declineReason, isNull);
      expect(unknown.declineNote, isNull);
    });

    test('a proposal missing a required number is unreadable', () {
      expect(
        () => ProposalDto.fromJson({...proposalJson(), 'version': null}),
        throwsFormatException,
      );
      expect(
        () => ProposalDto.fromJson({...proposalJson(), 'totalAmount': null}),
        throwsFormatException,
      );
    });

    test('a proposal not accepted yet has no contract nor credential hold', () {
      final proposal = ProposalDto.fromJson(proposalJson());

      expect(proposal.contractToken, isNull);
      expect(proposal.awaitingCredentials, isFalse);
      expect(proposal.pendingCredentials, isNull);
    });

    test('an accepted proposal reads the token of its contract', () {
      final proposal = ProposalDto.fromJson(
        proposalJson(contractToken: 'contract-1'),
      );

      expect(proposal.contractToken, 'contract-1');
    });

    test('the client view reads the hold without the pending documents', () {
      final proposal = ProposalDto.fromJson(
        proposalJson(awaitingCredentials: true),
      );

      expect(proposal.awaitingCredentials, isTrue);
      expect(proposal.pendingCredentials, isNull);
    });

    test('the driver view reads each pending document and its review', () {
      final proposal = ProposalDto.fromJson(
        proposalJson(
          awaitingCredentials: true,
          pendingCredentials: driverPendingCredentialsJson(),
        ),
      );

      final pending = proposal.pendingCredentials!;
      expect(pending.map((credential) => credential.requirement), [
        DocumentType.vehicleInspection,
        DocumentType.criminalRecord,
      ]);
      expect(pending.map((credential) => credential.inReview), [true, false]);
    });

    test('a pending document of an unknown requirement is skipped', () {
      final proposal = ProposalDto.fromJson(
        proposalJson(
          pendingCredentials: [
            {'requirement': 'NEW_REQUIREMENT', 'inReview': true},
            {'requirement': 'DRIVER_LICENSE', 'inReview': false},
          ],
        ),
      );

      expect(
        proposal.pendingCredentials!.map(
          (credential) => credential.requirement,
        ),
        [DocumentType.driverLicense],
      );
    });

    test('a proposal without an enrollment fee reads it as absent', () {
      final proposal = ProposalDto.fromJson(proposalJson(enrollmentFee: null));

      expect(proposal.enrollmentFeeCents, isNull);
    });
  });

  group('a missing token is unreadable', () {
    final cases = <String, void Function()>{
      'request token of the client view': () =>
          ClientServiceRequestDto.fromJson(
            withoutField(clientServiceRequestJson(), 'token'),
          ),
      'link token of the client view': () => ClientServiceRequestDto.fromJson(
        withoutField(clientServiceRequestJson(), 'clientDriverToken'),
      ),
      'driver token of the client view': () => ClientServiceRequestDto.fromJson(
        withoutField(clientServiceRequestJson(), 'driverToken'),
      ),
      'student token of the client view': () =>
          ClientServiceRequestDto.fromJson(
            withoutItemField(clientServiceRequestJson(), 'dependentToken'),
          ),
      'request token of the driver view': () =>
          DriverServiceRequestDto.fromJson(
            withoutField(driverServiceRequestJson(), 'token'),
          ),
      'link token of the driver view': () => DriverServiceRequestDto.fromJson(
        withoutField(driverServiceRequestJson(), 'clientDriverToken'),
      ),
      'student token of the driver view': () =>
          DriverServiceRequestDto.fromJson(
            withoutItemField(driverServiceRequestJson(), 'dependentToken'),
          ),
      'token of the current proposal': () => ClientServiceRequestDto.fromJson(
        clientServiceRequestJson(
          currentProposal: withoutField(proposalSummaryJson(), 'token'),
        ),
      ),
      'proposal token': () =>
          ProposalDto.fromJson(withoutField(proposalJson(), 'token')),
      'request token of the proposal': () => ProposalDto.fromJson(
        withoutField(proposalJson(), 'serviceRequestToken'),
      ),
      'link token of the proposal': () => ProposalDto.fromJson(
        withoutField(proposalJson(), 'clientDriverToken'),
      ),
      'student token of the proposal': () => ProposalDto.fromJson(
        withoutItemField(proposalJson(), 'dependentToken'),
      ),
    };

    for (final MapEntry(key: description, value: read) in cases.entries) {
      test(description, () => expect(read, throwsFormatException));
    }

    test('an empty token is as unreadable as a missing one', () {
      expect(
        () => ProposalDto.fromJson({...proposalJson(), 'token': ''}),
        throwsFormatException,
      );
    });

    test('the conversation and the van token may be absent', () {
      final request = ClientServiceRequestDto.fromJson(
        withoutField(clientServiceRequestJson(), 'conversationToken'),
      );
      final proposal = ProposalDto.fromJson(proposalJson(vehicleToken: null));

      expect(request.conversationToken, isNull);
      expect(proposal.vehicle?.token, isNull);
    });
  });

  group('the student detail fields', () {
    test('the driver request item reads the school address', () {
      final json = driverServiceRequestJson();
      final item = (json['items']! as List).single as Map<String, Object?>;
      item['schoolAddress'] = addressJson();

      final address = DriverServiceRequestDto.fromJson(json)
          .items
          .single
          .schoolAddress;

      expect(address?.street, 'QNL 22');
      expect(address?.number, '10');
      expect(address?.cityName, 'Taguatinga');
      expect(address?.stateUf, 'DF');
    });

    test('a proposal reads the school, the pickup, the age and the wait', () {
      final json = proposalJson();
      json['driverWaitToleranceMinutes'] = 5;
      final item = (json['items']! as List).single as Map<String, Object?>;
      item.addAll({
        'dependentAge': 8,
        'schoolName': 'Colégio Delta',
        'schoolAddress': addressJson(),
        'pickupNeighborhood': 'Águas Claras',
        'pickupCityName': 'Brasília',
        'pickupStateUf': 'DF',
        'pickupAddress': addressJson(street: 'QNL 5'),
      });

      final proposal = ProposalDto.fromJson(json);
      final read = proposal.items.single;

      expect(proposal.driverWaitToleranceMinutes, 5);
      expect(read.dependentAge, 8);
      expect(read.schoolName, 'Colégio Delta');
      expect(read.schoolAddress?.street, 'QNL 22');
      expect(read.pickupNeighborhood, 'Águas Claras');
      expect(read.pickupCityName, 'Brasília');
      expect(read.pickupStateUf, 'DF');
      expect(read.pickupAddress?.street, 'QNL 5');
    });

    test('a proposal from before the fields reads them as absent', () {
      final proposal = ProposalDto.fromJson(proposalJson());
      final item = proposal.items.single;

      expect(proposal.driverWaitToleranceMinutes, isNull);
      expect(item.dependentAge, isNull);
      expect(item.schoolAddress, isNull);
      expect(item.pickupAddress, isNull);
    });
  });
}
