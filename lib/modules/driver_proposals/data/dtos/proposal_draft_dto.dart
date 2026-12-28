import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/driver_proposals/data/dtos/proposal_conditions_dto.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_conditions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

part 'proposal_draft_dto.freezed.dart';
part 'proposal_draft_dto.g.dart';

@freezed
abstract class ProposalDraftDto with _$ProposalDraftDto {
  const factory ProposalDraftDto({
    required List<ProposalDraftItemDto> items,
    required ProposalConditionsDto conditions,
    required String message,
    String? previousProposalToken,
    int? totalAmountCents,
    int? installments,
    DateTime? startsOn,
    DateTime? endsOn,
  }) = _ProposalDraftDto;

  const ProposalDraftDto._();

  factory ProposalDraftDto.fromJson(Map<String, Object?> json) =>
      _$ProposalDraftDtoFromJson(json);

  factory ProposalDraftDto.ofDraft(
    ProposalDraft draft, {
    required String? previousProposalToken,
  }) {
    return ProposalDraftDto(
      previousProposalToken: previousProposalToken,
      items: [
        for (final item in draft.items) ProposalDraftItemDto.ofItem(item),
      ],
      conditions: ProposalConditionsDto.ofConditions(
        ProposalConditions.ofDraft(draft),
      ),
      message: draft.message,
      totalAmountCents: draft.totalAmountCents,
      installments: draft.installments,
      startsOn: draft.startsOn,
      endsOn: draft.endsOn,
    );
  }

  // Null when the students are not the ones of the request anymore.
  ProposalDraft? restoreOver(ProposalDraft requested) {
    final savedItems = {for (final item in items) item.dependentToken: item};
    final hasSameStudents =
        savedItems.length == requested.items.length &&
        requested.items.every(
          (item) => savedItems.containsKey(item.dependentToken),
        );
    if (!hasSameStudents) return null;
    return conditions
        .toConditions()
        .applyTo(requested)
        .copyWith(
          items: [
            for (final item in requested.items)
              savedItems[item.dependentToken]!.restoreOver(item),
          ],
          totalAmountCents: () => totalAmountCents,
          installments: () => installments,
          startsOn: () => startsOn,
          endsOn: () => endsOn,
          message: message,
        );
  }
}

@freezed
abstract class ProposalDraftItemDto with _$ProposalDraftItemDto {
  const factory ProposalDraftItemDto({
    required String dependentToken,
    required List<ProposalDraftSlotDto> slots,
  }) = _ProposalDraftItemDto;

  const ProposalDraftItemDto._();

  factory ProposalDraftItemDto.fromJson(Map<String, Object?> json) =>
      _$ProposalDraftItemDtoFromJson(json);

  factory ProposalDraftItemDto.ofItem(ProposalDraftItem item) {
    return ProposalDraftItemDto(
      dependentToken: item.dependentToken,
      slots: [
        for (final MapEntry(key: (weekday, leg), value: time)
            in item.timesBySlot.entries)
          ProposalDraftSlotDto(weekday: weekday, leg: leg, time: time?.toApi()),
      ],
    );
  }

  ProposalDraftItem restoreOver(ProposalDraftItem requested) {
    return requested.copyWith(
      timesBySlot: {
        for (final slot in slots)
          if (requested.isRequested(slot.weekday, slot.leg))
            (slot.weekday, slot.leg): ClockTime.fromApi(slot.time),
      },
    );
  }
}

@freezed
abstract class ProposalDraftSlotDto with _$ProposalDraftSlotDto {
  const factory ProposalDraftSlotDto({
    required Weekday weekday,
    required RouteLeg leg,
    String? time,
  }) = _ProposalDraftSlotDto;

  factory ProposalDraftSlotDto.fromJson(Map<String, Object?> json) =>
      _$ProposalDraftSlotDtoFromJson(json);
}
