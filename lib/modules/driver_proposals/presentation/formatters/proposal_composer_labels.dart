import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/send_obstacle.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';

// Null for what is only not filled yet: the empty field already tells it.
String? proposalDraftErrorLabel(
  AppLocalizations l10n,
  ProposalDraftError error,
) {
  return switch (error) {
    ProposalDraftError.totalBelowOneCentPerInstallment =>
      l10n.proposalComposerErrorBelowOneCent,
    ProposalDraftError.startDateInPast => l10n.proposalComposerErrorStartInPast,
    ProposalDraftError.endNotAfterStart =>
      l10n.proposalComposerErrorEndNotAfterStart,
    ProposalDraftError.periodTooLong => l10n.proposalComposerErrorPeriodTooLong(
      proposalMaxPeriodMonths,
    ),
    ProposalDraftError.studentWithoutLeg =>
      l10n.proposalComposerErrorStudentWithoutLeg,
    _ => null,
  };
}

List<String> proposalDraftErrorLabels(
  AppLocalizations l10n,
  Set<ProposalDraftError> errors,
) {
  return [for (final error in errors) ?proposalDraftErrorLabel(l10n, error)];
}

// The first step that keeps the proposal from being sent.
ProposalComposerStep? findStepWithErrors(Set<ProposalDraftError> errors) {
  for (final step in ProposalComposerStep.values) {
    if (step == ProposalComposerStep.review) return null;
    if (errorsOfStep(errors, step).isNotEmpty) return step;
  }
  return null;
}

String proposalComposerStepTitle(
  AppLocalizations l10n,
  ProposalComposerStep step, {
  required bool isNewVersion,
}) {
  return switch (step) {
    ProposalComposerStep.price => l10n.proposalComposerValuesTitle,
    ProposalComposerStep.schedule => l10n.driverAdjustmentSchedule,
    ProposalComposerStep.conditions => l10n.proposalDetailConditionsTitle,
    ProposalComposerStep.review =>
      isNewVersion
          ? l10n.proposalComposerReviewVersion
          : l10n.proposalComposerReviewTitle,
  };
}

String blockedDocumentTitle(AppLocalizations l10n, BlockedDocument document) {
  final type = documentTypeLabel(l10n, document.type);
  final van = document.van;
  return van == null
      ? type
      : l10n.proposalComposerDocumentOfVan(type, van.model);
}

String? blockedDocumentSituation(
  AppLocalizations l10n,
  BlockedDocument document,
) {
  final expiredOn = document.expiredOn;
  return switch (document.situation) {
    DocumentSituation.expired =>
      expiredOn == null
          ? l10n.proposalComposerDocumentExpired
          : l10n.proposalComposerDocumentExpiredOn(
              formatDayAndMonth(l10n, expiredOn),
            ),
    DocumentSituation.rejected => l10n.proposalComposerDocumentRejected(
      document.type.name,
    ),
    DocumentSituation.missing => l10n.proposalComposerDocumentMissing(
      document.type.name,
    ),
    DocumentSituation.inReview || null => null,
  };
}

String proposalComposerTitle(
  AppLocalizations l10n, {
  required bool isNewVersion,
}) {
  return isNewVersion
      ? l10n.proposalComposerVersionTitle
      : l10n.proposalComposerTitle;
}

// The step in the middle of a sentence.
String proposalComposerStepName(
  AppLocalizations l10n,
  ProposalComposerStep step,
) {
  return switch (step) {
    ProposalComposerStep.price => l10n.driverAdjustmentMonthly,
    ProposalComposerStep.schedule => l10n.driverAdjustmentSchedule,
    ProposalComposerStep.conditions ||
    ProposalComposerStep.review => l10n.proposalDetailConditionsTitle,
  };
}
