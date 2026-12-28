import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_conditions_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_schedule_step.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_proposal_view.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class ComposerReviewStep extends StatelessWidget {
  const ComposerReviewStep({
    required this.state,
    required this.setup,
    required this.cubit,
    required this.onResolveVan,
    super.key,
  });

  final ProposalComposerState state;
  final ProposalComposerSetup setup;
  final ProposalComposerCubit cubit;
  final ValueChanged<DriverVan> onResolveVan;

  void editConditions() => cubit.openStep(ProposalComposerStep.conditions);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final draft = setup.draft;
    final reviewIssues = setup.reviewIssues;
    final stepWithErrors = findStepWithErrors(state.errors);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (setup.vanSwap case final swap?) ...[
          VanepNoticeBanner(
            icon: Icons.swap_horiz,
            title: l10n.proposalComposerVanChangedTitle,
            message: l10n.proposalComposerVanChanged(
              documentSituationLabel(
                l10n,
                swap.reason.type,
                swap.reason.situation,
              ),
              swap.previous.model,
              swap.chosen.model,
            ),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (reviewIssues.isNotEmpty) ...[
          InReviewNotice(issues: reviewIssues),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (stepWithErrors != null) ...[
          IncompleteStepNotice(
            step: stepWithErrors,
            errors: errorsOfStep(state.errors, stepWithErrors),
            isNewVersion: setup.isNewVersion,
            onFix: () => cubit.openStep(stepWithErrors),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if ((
              state.monthlyAmountCents,
              draft.installments,
              draft.totalAmountCents,
            )
            case (
              final monthlyCents?,
              final installments?,
              final totalCents?,
            )) ...[
          ReviewPriceCard(
            monthlyCents: monthlyCents,
            totalCents: totalCents,
            installments: installments,
            previous: setup.previousVersion,
            onEdit: () => cubit.openStep(ProposalComposerStep.price),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        DriverSection(
          title: l10n.driverAdjustmentSchedule,
          actionLabel: l10n.proposalComposerEdit,
          onAction: () => cubit.openStep(ProposalComposerStep.schedule),
          child: VanepMenuCard(items: buildStudentItems(context)),
        ),
        const SizedBox(height: detailSectionSpacing),
        DriverSection(
          title: l10n.proposalDetailConditionsTitle,
          actionLabel: l10n.proposalComposerEdit,
          onAction: editConditions,
          child: Column(
            children: [
              if (setup.vans.isNotEmpty) ...[
                ComposerVanSelector(
                  setup: setup,
                  cubit: cubit,
                  onResolveVan: onResolveVan,
                ),
                const SizedBox(height: 10),
              ],
              DraftConditionsCard(draft: draft),
            ],
          ),
        ),
        const SizedBox(height: detailSectionSpacing),
        ComposerMessageField(
          message: draft.message,
          onChanged: cubit.changeMessage,
        ),
      ],
    );
  }

  List<VanepMenuItem> buildStudentItems(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return [
      for (final item in setup.draft.items)
        if (requestItemOf(setup.request, item) case final requested)
          studentMenuItem(
            name: requested.dependentFirstName,
            seed: requested.dependentToken,
            subtitle: studentAgeLabel(l10n, requested.dependentAge),
            onTap: () => openStudentDetail(
              context,
              title: requested.dependentFirstName,
              caption: proposalComposerTitle(
                l10n,
                isNewVersion: setup.isNewVersion,
              ),
              content: driverRequestStudentContent(
                l10n,
                requested,
                slots: item.slotsToSend,
              ),
            ),
          ),
    ];
  }
}

class ReviewPriceCard extends StatelessWidget {
  const ReviewPriceCard({
    required this.monthlyCents,
    required this.totalCents,
    required this.installments,
    required this.previous,
    required this.onEdit,
    super.key,
  });

  final int monthlyCents;
  final int totalCents;
  final int installments;
  final Proposal? previous;
  final VoidCallback onEdit;

  // What changed in the price, or null when it is the same.
  String? describePrevious(AppLocalizations l10n) {
    final previous = this.previous;
    if (previous == null) return null;
    final was = [
      if (previous.installmentAmountCents != monthlyCents)
        l10n.driverAdjustmentPerMonth(
          formatMoney(l10n, previous.installmentAmountCents),
        ),
      if (previous.installments != installments)
        l10n.installmentsCount(previous.installments),
    ];
    return was.isEmpty ? null : l10n.proposalComposerWas(was.join(' · '));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final previousPrice = describePrevious(l10n);
    return VanepCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverProposalPrice(
            amountCents: monthlyCents,
            installments: installments,
          ),
          if (previousPrice != null) ...[
            const SizedBox(height: 4),
            Text(previousPrice, style: context.typography.cardSubtitle),
          ],
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: context.palette.divider),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.driverReviewTotal(formatMoney(l10n, totalCents)),
                  style: context.typography.ratingLabel.copyWith(fontSize: 14),
                ),
              ),
              VanepLinkButton(
                label: l10n.proposalComposerEdit,
                onPressed: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class InReviewNotice extends StatelessWidget {
  const InReviewNotice({required this.issues, super.key});

  final List<CredentialIssue> issues;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepNoticeBanner(
      icon: Icons.hourglass_top,
      title: issues.length == 1
          ? documentSituationLabel(
              l10n,
              issues.single.type,
              DocumentSituation.inReview,
            )
          : l10n.proposalComposerReviewMany,
      message: l10n.proposalComposerReviewMessage,
    );
  }
}

// A draft opened straight in the review can have a step to finish.
class IncompleteStepNotice extends StatelessWidget {
  const IncompleteStepNotice({
    required this.step,
    required this.errors,
    required this.isNewVersion,
    required this.onFix,
    super.key,
  });

  final ProposalComposerStep step;
  final Set<ProposalDraftError> errors;
  final bool isNewVersion;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = proposalDraftErrorLabels(l10n, errors);
    return VanepNoticeBanner(
      icon: Icons.error_outline,
      title: l10n.proposalComposerIncomplete(
        proposalComposerStepName(l10n, step),
      ),
      message: labels.isEmpty ? null : labels.join('\n'),
      actionLabel: l10n.proposalComposerFix,
      onAction: onFix,
    );
  }
}

class ComposerMessageField extends StatefulWidget {
  const ComposerMessageField({
    required this.message,
    required this.onChanged,
    super.key,
  });

  final String message;
  final ValueChanged<String> onChanged;

  @override
  State<ComposerMessageField> createState() => ComposerMessageFieldState();
}

class ComposerMessageFieldState extends State<ComposerMessageField> {
  late final controller = TextEditingController(text: widget.message);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepTextField(
      label: l10n.proposalAdjustmentMessage,
      labelTrailing: Text(
        l10n.driverFieldOptional,
        style: context.typography.cardSubtitle,
      ),
      controller: controller,
      maxLength: proposalMessageMaxLength,
      minLines: 2,
      maxLines: 6,
      onChanged: widget.onChanged,
    );
  }
}
