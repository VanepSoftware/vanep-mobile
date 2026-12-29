import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_shortcut_grid.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/monthly_amount.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjusted_proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/adjustment_change.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/pending_adjustments.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/adjustment_change_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

// How the page speaks of what was asked. One type has its own words; several
// together, or only a message, use the general ones.
class AdjustmentWording extends Equatable {
  const AdjustmentWording({
    required this.propose,
    required this.keep,
    required this.firstStep,
    this.accept,
  });

  factory AdjustmentWording.of(
    AppLocalizations l10n,
    List<AdjustmentChange> changes,
  ) {
    if (changes.length != 1) {
      return AdjustmentWording(
        propose: l10n.driverProposalChange,
        keep: l10n.driverAdjustmentKeepProposal,
        accept: changes.isEmpty ? null : l10n.driverAdjustmentAcceptAll,
        firstStep: ProposalComposerStep.review,
      );
    }
    return switch (changes.single) {
      PriceAdjustmentChange(:final beforeCents, :final afterCents) =>
        AdjustmentWording(
          propose: l10n.driverAdjustmentProposePrice,
          keep: l10n.driverAdjustmentKeepValue(formatMoney(l10n, beforeCents)),
          accept: l10n.driverAdjustmentAcceptValue(
            formatMoney(l10n, afterCents),
          ),
          firstStep: ProposalComposerStep.price,
        ),
      InstallmentsAdjustmentChange(:final before, :final after) =>
        AdjustmentWording(
          propose: l10n.driverAdjustmentProposeInstallments,
          keep: l10n.driverAdjustmentKeepValue(l10n.installmentsCount(before)),
          accept: l10n.driverAdjustmentAcceptValue(
            l10n.installmentsCount(after),
          ),
          firstStep: ProposalComposerStep.price,
        ),
      ScheduleAdjustmentChange() => AdjustmentWording(
        propose: l10n.driverAdjustmentProposeSchedule,
        keep: l10n.driverAdjustmentKeepSchedule,
        accept: l10n.driverAdjustmentAcceptSchedule,
        firstStep: ProposalComposerStep.schedule,
      ),
      final PeriodAdjustmentChange change => AdjustmentWording.ofPeriod(
        l10n,
        change,
      ),
    };
  }

  factory AdjustmentWording.ofPeriod(
    AppLocalizations l10n,
    PeriodAdjustmentChange change,
  ) {
    final (before, after) = change.hasNewEnd
        ? (change.endsOnBefore, change.endsOnAfter)
        : (change.startsOnBefore, change.startsOnAfter);
    final hasBoth = change.hasNewStart && change.hasNewEnd;
    return AdjustmentWording(
      propose: l10n.driverAdjustmentProposePeriod,
      keep: hasBoth
          ? l10n.driverAdjustmentKeepPeriod
          : l10n.driverAdjustmentKeepValue(
              formatDayAndShortMonth(l10n, before),
            ),
      accept: hasBoth
          ? l10n.driverAdjustmentAcceptPeriod
          : l10n.driverAdjustmentAcceptValue(
              formatDayAndShortMonth(l10n, after),
            ),
      firstStep: ProposalComposerStep.conditions,
    );
  }

  final String propose;

  final String keep;

  // Null when there is only a message, with nothing to accept.
  final String? accept;

  final ProposalComposerStep firstStep;

  @override
  List<Object?> get props => [propose, keep, accept, firstStep];
}

List<AdjustmentChange> findPendingChanges(DriverNegotiationDetail detail) {
  final proposal = detail.latestProposal;
  if (proposal == null) return const [];
  return [
    for (final suggestion in latestSuggestionsOf(detail.pendingAdjustments))
      if (describeAdjustmentChange(proposal, suggestion) case final change
          when !change.isEmpty)
        change,
  ];
}

class DriverAdjustmentView extends StatelessWidget {
  const DriverAdjustmentView({
    required this.detail,
    required this.proposal,
    required this.changes,
    required this.shortcuts,
    required this.onEnd,
    super.key,
  });

  final DriverNegotiationDetail detail;
  final Proposal proposal;
  final List<AdjustmentChange> changes;
  final List<VanepShortcut> shortcuts;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notes = [
      for (final adjustment in detail.pendingAdjustments)
        if (adjustment.note?.trim() case final note? when note.isNotEmpty) note,
    ];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        for (final change in changes) ...[
          AdjustmentChangeSection(
            change: change,
            isOnlyChange: changes.length == 1,
            hasManyStudents: proposal.items.length > 1,
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (changes.whereType<InstallmentsAdjustmentChange>().firstOrNull
            case final change? when changes.length == 1) ...[
          MonthlyByInstallmentsSection(
            detail: detail,
            proposal: proposal,
            change: change,
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (notes.isNotEmpty) ...[
          DetailTextSection(
            title: l10n.driverRequestFamilyMessage,
            text: notes.join('\n\n'),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        VanepShortcutGrid(shortcuts: shortcuts),
        const SizedBox(height: detailSectionSpacing),
        VanepSecondaryButton(
          label: l10n.driverNegotiationEndTitle,
          isDestructive: true,
          onPressed: onEnd,
        ),
      ],
    );
  }
}

class AdjustmentChangeSection extends StatelessWidget {
  const AdjustmentChangeSection({
    required this.change,
    required this.isOnlyChange,
    required this.hasManyStudents,
    super.key,
  });

  final AdjustmentChange change;
  final bool isOnlyChange;
  final bool hasManyStudents;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (change) {
      PriceAdjustmentChange(:final beforeCents, :final afterCents) =>
        DriverSection(
          title: isOnlyChange ? null : l10n.driverAdjustmentPrice,
          child: BeforeAndAfter(
            before: formatMoney(l10n, beforeCents),
            after: formatMoney(l10n, afterCents),
          ),
        ),
      InstallmentsAdjustmentChange(:final before, :final after) =>
        DriverSection(
          title: isOnlyChange ? null : l10n.driverAdjustmentInstallments,
          child: BeforeAndAfter(
            before: l10n.installmentsCount(before),
            after: l10n.installmentsCount(after),
          ),
        ),
      final PeriodAdjustmentChange change => Column(
        children: [
          if (change.hasNewStart)
            DriverSection(
              title: l10n.driverAdjustmentStart,
              child: BeforeAndAfter(
                before: formatDayAndShortMonth(l10n, change.startsOnBefore),
                after: formatDayAndShortMonth(l10n, change.startsOnAfter),
              ),
            ),
          if (change.hasNewStart && change.hasNewEnd)
            const SizedBox(height: detailSectionSpacing),
          if (change.hasNewEnd)
            DriverSection(
              title: l10n.driverAdjustmentEnd,
              child: BeforeAndAfter(
                before: formatDayAndShortMonth(l10n, change.endsOnBefore),
                after: formatDayAndShortMonth(l10n, change.endsOnAfter),
              ),
            ),
        ],
      ),
      ScheduleAdjustmentChange(:final students) => Column(
        children: [
          for (final (index, student) in students.indexed) ...[
            if (index > 0) const SizedBox(height: detailSectionSpacing),
            DriverSection(
              title: hasManyStudents
                  ? l10n.driverAdjustmentScheduleOf(student.dependentFirstName)
                  : l10n.driverAdjustmentSchedule,
              child: WeekdayChangesCard(days: student.days),
            ),
          ],
        ],
      ),
    };
  }
}

class BeforeAndAfter extends StatelessWidget {
  const BeforeAndAfter({required this.before, required this.after, super.key});

  final String before;
  final String after;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return MergeSemantics(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AdjustmentValueCard(
                label: l10n.driverAdjustmentYours,
                value: before,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                Icons.arrow_forward,
                size: 20,
                color: context.palette.action,
              ),
            ),
            Expanded(
              child: AdjustmentValueCard(
                label: l10n.driverProposalsAdjustmentRequested,
                value: after,
                isAsked: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdjustmentValueCard extends StatelessWidget {
  const AdjustmentValueCard({
    required this.label,
    required this.value,
    this.isAsked = false,
    super.key,
  });

  final String label;
  final String value;
  final bool isAsked;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return VanepCard(
      borderColor: isAsked ? palette.action : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.typography.cardSubtitle),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: context.typography.heroTitle.copyWith(
                color: isAsked ? palette.textPrimary : palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WeekdayChangesCard extends StatelessWidget {
  const WeekdayChangesCard({required this.days, super.key});

  final List<WeekdayChange> days;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Column(
        children: [
          for (final (index, day) in days.indexed) ...[
            if (index > 0)
              Divider(height: 1, thickness: 1, color: palette.divider),
            WeekdayChangeRow(day: day),
          ],
        ],
      ),
    );
  }
}

class WeekdayChangeRow extends StatelessWidget {
  const WeekdayChangeRow({required this.day, super.key});

  final WeekdayChange day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final change = formatWeekdayChange(l10n, day);
    final style = context.typography.cardSubtitle.copyWith(fontSize: 14);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Text(
              weekdayLabel(l10n, day.weekday),
              style: context.typography.sectionTitle.copyWith(fontSize: 14),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(change.before, style: style),
                  Icon(Icons.arrow_forward, size: 17, color: palette.action),
                  Text(
                    change.after,
                    style: style.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Fewer installments of the same contract cost more a month, so both are
// shown before the driver accepts.
class MonthlyByInstallmentsSection extends StatelessWidget {
  const MonthlyByInstallmentsSection({
    required this.detail,
    required this.proposal,
    required this.change,
    super.key,
  });

  final DriverNegotiationDetail detail;
  final Proposal proposal;
  final InstallmentsAdjustmentChange change;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final accepted = applyPendingAdjustments(proposal, detail.request);
    final monthly = monthlyAmountOf(accepted) ?? 0;
    return DriverSection(
      title: l10n.driverAdjustmentMonthly,
      child: VanepInfoCard(
        items: [
          for (final (count, cents) in [
            (change.before, proposal.installmentAmountCents),
            (change.after, monthly),
          ])
            VanepInfoItem(
              label: l10n.driverAdjustmentInCount(count),
              value: l10n.driverAdjustmentPerMonth(formatMoney(l10n, cents)),
            ),
        ],
      ),
    );
  }
}
