import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_suggestion.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// Accepting an adjustment is sending a new version: the current one with the
// pending suggestions applied.
ProposalDraft applyPendingAdjustments(
  Proposal proposal,
  ServiceRequest request,
) {
  final suggestions = latestSuggestionsOf(pendingAdjustmentsOf(proposal));
  final period = suggestions.whereType<PeriodSuggestion>().firstOrNull;
  final schedule = suggestions.whereType<ScheduleSuggestion>().firstOrNull;
  final draft = applyPayment(
    ProposalDraft.fromProposal(proposal, request),
    price: suggestions.whereType<PriceSuggestion>().firstOrNull,
    installments: suggestions.whereType<InstallmentsSuggestion>().firstOrNull,
  );
  return applyNewWeeks(applyPeriod(draft, period), schedule);
}

// A new price is the amount of each installment, so it sets the total. New
// installments alone keep the total of the contract: 12x of R$ 340 becomes
// 10x of R$ 408.
ProposalDraft applyPayment(
  ProposalDraft draft, {
  PriceSuggestion? price,
  InstallmentsSuggestion? installments,
}) {
  final count = installments?.installments ?? draft.installments;
  if (price == null || count == null) return draft.withInstallments(count);
  return draft
      .withInstallments(count)
      .withTotalAmount(price.installmentAmountCents * count);
}

ProposalDraft applyPeriod(ProposalDraft draft, PeriodSuggestion? period) {
  if (period == null) return draft;
  return draft.withStartsOn(period.startsOn).withEndsOn(period.endsOn);
}

ProposalDraft applyNewWeeks(ProposalDraft draft, ScheduleSuggestion? schedule) {
  var updated = draft;
  for (final student in schedule?.students ?? const <StudentWeekSuggestion>[]) {
    updated = updated.withItem(
      student.dependentToken,
      (item) => item.withWeek(student.slots),
    );
  }
  return updated;
}
