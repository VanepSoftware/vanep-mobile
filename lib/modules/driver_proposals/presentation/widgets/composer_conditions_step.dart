import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/proposal_composer_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/composer_condition_sheets.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_van_selector.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class ComposerConditionsStep extends StatelessWidget {
  const ComposerConditionsStep({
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

  Future<void> editPeriod(BuildContext context) async {
    final period = await showVanepSheet<ProposalPeriod>(
      context: context,
      builder: (_) => PeriodSheet(
        today: state.today,
        startsOn: setup.draft.startsOn,
        endsOn: setup.draft.endsOn,
      ),
    );
    if (period == null) return;
    await cubit.changePeriod(period.startsOn, period.endsOn);
  }

  Future<void> editDueDay(BuildContext context) async {
    final dueDay = await showVanepSheet<int>(
      context: context,
      builder: (_) => DueDaySheet(dueDay: setup.draft.dueDay),
    );
    if (dueDay != null) cubit.changeDueDay(dueDay);
  }

  Future<void> editEnrollmentFee(BuildContext context) async {
    final fee = await showVanepSheet<EnrollmentFee>(
      context: context,
      builder: (_) => EnrollmentFeeSheet(cents: setup.draft.enrollmentFeeCents),
    );
    if (fee != null) cubit.changeEnrollmentFee(fee.cents);
  }

  Future<void> editAdjustmentPolicy(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final policy = await showVanepSheet<ProposalAdjustmentPolicy>(
      context: context,
      builder: (_) => PolicySheet(
        title: l10n.proposalDetailAdjustment,
        options: ProposalAdjustmentPolicy.values,
        selected: setup.draft.adjustmentPolicy,
        labelOf: (option) => adjustmentPolicyLabel(l10n, option),
      ),
    );
    if (policy != null) cubit.changeAdjustmentPolicy(policy);
  }

  Future<void> editCancellationPolicy(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final policy = await showVanepSheet<ProposalCancellationPolicy>(
      context: context,
      builder: (_) => PolicySheet(
        title: l10n.proposalDetailCancellation,
        options: ProposalCancellationPolicy.values,
        selected: setup.draft.cancellationPolicy,
        labelOf: (option) => cancellationPolicyLabel(l10n, option),
      ),
    );
    if (policy != null) cubit.changeCancellationPolicy(policy);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (setup.vans.isNotEmpty) ...[
          ComposerVanSelector(
            setup: setup,
            cubit: cubit,
            onResolveVan: onResolveVan,
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        DraftConditionsCard(
          draft: setup.draft,
          onPeriod: () => editPeriod(context),
          onDueDay: () => editDueDay(context),
          onEnrollmentFee: () => editEnrollmentFee(context),
          onAdjustmentPolicy: () => editAdjustmentPolicy(context),
          onCancellationPolicy: () => editCancellationPolicy(context),
        ),
        for (final error in proposalDraftErrorLabels(l10n, state.stepErrors))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              error,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.dangerText,
              ),
            ),
          ),
        // A new version answers one family: it does not change what the
        // driver always uses.
        if (!setup.isNewVersion) ...[
          const SizedBox(height: detailSectionSpacing),
          KeepConditionsCard(
            keepsConditions: state.keepsConditions,
            onChanged: cubit.changeKeepsConditions,
          ),
        ],
      ],
    );
  }
}

class ComposerVanSelector extends StatelessWidget {
  const ComposerVanSelector({
    required this.setup,
    required this.cubit,
    required this.onResolveVan,
    super.key,
  });

  final ProposalComposerSetup setup;
  final ProposalComposerCubit cubit;
  final ValueChanged<DriverVan> onResolveVan;

  @override
  Widget build(BuildContext context) {
    final options = setup.vanOptions;
    return DriverVanSelector(
      options: options,
      chosen: findChosenOption(options, setup.draft.vehicleToken),
      onChoose: (van) => cubit.chooseVehicle(van.token),
      onResolve: onResolveVan,
    );
  }
}

VanOption? findChosenOption(List<VanOption> options, String? vehicleToken) {
  for (final option in options) {
    if (option.van.token == vehicleToken) return option;
  }
  return null;
}

// Without the callbacks the conditions are only read.
class DraftConditionsCard extends StatelessWidget {
  const DraftConditionsCard({
    required this.draft,
    this.onPeriod,
    this.onDueDay,
    this.onEnrollmentFee,
    this.onAdjustmentPolicy,
    this.onCancellationPolicy,
    super.key,
  });

  final ProposalDraft draft;
  final VoidCallback? onPeriod;
  final VoidCallback? onDueDay;
  final VoidCallback? onEnrollmentFee;
  final VoidCallback? onAdjustmentPolicy;
  final VoidCallback? onCancellationPolicy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final startsOn = draft.startsOn;
    final endsOn = draft.endsOn;
    final dueDay = draft.dueDay;
    final fee = draft.enrollmentFeeCents;
    return VanepInfoCard(
      items: [
        VanepInfoItem(
          icon: Icons.date_range_outlined,
          label: l10n.proposalConditionPeriod,
          value: startsOn == null || endsOn == null
              ? l10n.proposalComposerChoose
              : formatCalendarDayRange(l10n, startsOn, endsOn),
          valueColor: startsOn == null || endsOn == null
              ? context.palette.action
              : null,
          onTap: onPeriod,
        ),
        VanepInfoItem(
          icon: Icons.event_repeat_outlined,
          label: l10n.proposalDetailDueDay,
          value: dueDay == null
              ? l10n.proposalComposerChoose
              : l10n.proposalConditionDueDay(dueDay),
          valueColor: dueDay == null ? context.palette.action : null,
          onTap: onDueDay,
        ),
        if (fee != null || onEnrollmentFee != null)
          VanepInfoItem(
            icon: Icons.bookmark_border,
            label: l10n.proposalDetailEnrollmentFee,
            value: fee == null
                ? l10n.proposalComposerFeeOptional
                : formatMoney(l10n, fee),
            valueColor: fee == null ? context.palette.textSecondary : null,
            onTap: onEnrollmentFee,
          ),
        VanepInfoItem(
          icon: Icons.trending_up,
          label: l10n.proposalDetailAdjustment,
          value: adjustmentPolicyLabel(l10n, draft.adjustmentPolicy),
          onTap: onAdjustmentPolicy,
        ),
        VanepInfoItem(
          icon: Icons.event_busy_outlined,
          label: l10n.proposalDetailCancellation,
          value: cancellationPolicyLabel(l10n, draft.cancellationPolicy),
          onTap: onCancellationPolicy,
        ),
      ],
    );
  }
}

class KeepConditionsCard extends StatelessWidget {
  const KeepConditionsCard({
    required this.keepsConditions,
    required this.onChanged,
    super.key,
  });

  final bool keepsConditions;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      onTap: () => onChanged(!keepsConditions),
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.proposalComposerKeepConditions,
                    style: context.typography.sectionTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.proposalComposerKeepConditionsHint,
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: keepsConditions,
              activeTrackColor: context.palette.action,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
