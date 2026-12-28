import 'package:vanep_mobile/core/domain/iso_calendar_date.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/negotiations/data/dtos/negotiation_json.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/draft_text.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_field.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/request_decline_reason.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/core/domain/schedule/schedule_slot.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';

Map<String, Object?> serviceRequestDraftToJson(ServiceRequestDraft draft) {
  return {
    'driverToken': draft.driverToken,
    if (draft.desiredStartDate case final date?)
      'desiredStartDate': formatIsoCalendarDate(date),
    'notes': ?draft.notesToSend,
    'items': [
      for (final item in draft.items)
        {
          'dependentToken': item.dependentToken,
          'days': [
            for (final MapEntry(key: weekday, value: legs)
                in item.daysToSend.entries)
              {
                'weekday': Weekday.toApi(weekday),
                'needsOutbound': legs.contains(RouteLeg.outbound),
                'needsReturn': legs.contains(RouteLeg.homebound),
              },
          ],
        },
    ],
  };
}

Map<String, Object?> proposalDraftToJson(ProposalDraft draft) {
  return {
    if (draft.startsOn case final startsOn?)
      'startsOn': formatIsoCalendarDate(startsOn),
    if (draft.endsOn case final endsOn?)
      'endsOn': formatIsoCalendarDate(endsOn),
    if (draft.totalAmountCents case final total?)
      'totalAmount': centsToAmount(total),
    'installments': ?draft.installments,
    'dueDay': ?draft.dueDay,
    if (draft.enrollmentFeeCents case final fee?)
      'enrollmentFee': centsToAmount(fee),
    'adjustmentPolicy': ProposalAdjustmentPolicy.toApi(draft.adjustmentPolicy),
    'cancellationPolicy': ProposalCancellationPolicy.toApi(
      draft.cancellationPolicy,
    ),
    'vehicleToken': ?draft.vehicleToken,
    'validDays': draft.validDays,
    'message': ?draft.messageToSend,
    'items': [
      for (final item in draft.items)
        {
          'dependentToken': item.dependentToken,
          'slots': scheduleSlotsToJson(item.slotsToSend),
        },
    ],
  };
}

Map<String, Object?> proposalAdjustmentDraftToJson(
  ProposalAdjustmentDraft draft,
) {
  return {
    'field': ProposalAdjustmentField.toApi(draft.field),
    if (draft.suggestion case final suggestion?)
      'suggestion': adjustmentSuggestionToJson(suggestion),
    'note': ?draft.noteToSend,
  };
}

Map<String, Object?> adjustmentSuggestionToJson(
  ProposalAdjustmentSuggestion suggestion,
) {
  return switch (suggestion) {
    PriceSuggestion(:final installmentAmountCents) => {
      'installmentAmount': centsToAmount(installmentAmountCents),
    },
    InstallmentsSuggestion(:final installments) => {
      'installments': installments,
    },
    PeriodSuggestion(:final startsOn, :final endsOn) => {
      'startsOn': formatIsoCalendarDate(startsOn),
      'endsOn': formatIsoCalendarDate(endsOn),
    },
    ScheduleSuggestion(:final students) => {
      'students': [
        for (final student in students)
          {
            'dependentToken': student.dependentToken,
            'slots': scheduleSlotsToJson(student.slots),
          },
      ],
    },
  };
}

List<Map<String, Object?>> scheduleSlotsToJson(Iterable<ScheduleSlot> slots) {
  return [
    for (final slot in slots)
      {
        'weekday': Weekday.toApi(slot.weekday),
        'leg': RouteLeg.toApi(slot.leg),
        'shift': OperationShift.toApi(slot.shift),
        'pickupTime': slot.pickupTime.toApi(),
      },
  ];
}

Map<String, Object?> acceptToJson(ChildDataConsent consent) {
  return {'childDataConsent': true};
}

Map<String, Object?> proposalDeclineToJson(
  ProposalDeclineReason reason,
  String note,
) {
  return {
    'reason': ProposalDeclineReason.toApi(reason),
    'note': ?trimmedOrNull(note),
  };
}

Map<String, Object?> requestDeclineToJson(
  RequestDeclineReason reason,
  String note,
) {
  return {
    'reason': RequestDeclineReason.toApi(reason),
    'note': ?trimmedOrNull(note),
  };
}
