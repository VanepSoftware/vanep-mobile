import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_cancelled_view.dart';

const double cancelledSectionSpacing = 20;

class ContractCancelledBody extends StatelessWidget {
  const ContractCancelledBody({
    required this.view,
    required this.onOpenSignedPdf,
    super.key,
  });

  final ContractCancelledView view;
  final VoidCallback onOpenSignedPdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        VanepOutcomeHeader(
          icon: Icons.block,
          tone: VanepOutcomeTone.danger,
          title: l10n.contractCancelledTitle,
        ),
        const SizedBox(height: 22),
        ContractCancelledReasonCard(reason: view.reason),
        const SizedBox(height: cancelledSectionSpacing),
        VanepSection(
          title: l10n.contractSignaturesTitle,
          child: VanepCard(
            child: VanepTimeline(
              marker: VanepTimelineMarker.icon,
              entries: [
                for (final line in view.lines)
                  VanepTimelineEntry(
                    label: line.label,
                    detail: line.detail,
                    state: timelineStateOfCancelledLine(line.mark),
                    isEmphasized: line.isEmphasized,
                    semanticLabel: cancelledLineSemanticsOf(l10n, line.mark),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: cancelledSectionSpacing),
        VanepSection(
          title: l10n.contractSummaryTitle,
          child: VanepCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    VanepInitialAvatar(
                      name: view.partyName,
                      seed: view.partyName,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            view.partyName,
                            style: context.typography.cardTitle,
                          ),
                          if (view.partyCaption case final caption?)
                            Text(
                              caption,
                              style: context.typography.cardSubtitle,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                Divider(height: 24, color: palette.divider),
                for (final row in view.summaryRows)
                  VanepInfoRow(label: row.label, values: row.values),
              ],
            ),
          ),
        ),
        if (view.signedPdfVersion != null) ...[
          const SizedBox(height: 12),
          VanepMenuCard(
            items: [
              VanepMenuItem(
                label: l10n.contractSignedPdfRow,
                subtitle: l10n.contractSignedPdfRowHint,
                icon: Icons.picture_as_pdf_outlined,
                onTap: onOpenSignedPdf,
              ),
            ],
          ),
        ],
        const SizedBox(height: cancelledSectionSpacing),
        VanepNoticeBanner(
          tone: VanepNoticeTone.info,
          icon: iconOfCancelledNextMark(view.nextStepMark),
          message: view.nextStep,
        ),
      ],
    );
  }
}

const double reasonMarkSize = 44;

class ContractCancelledReasonCard extends StatelessWidget {
  const ContractCancelledReasonCard({required this.reason, super.key});

  final ContractCancelledReasonView reason;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.dangerSurface,
        border: Border.all(color: palette.dangerBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: ContractCancelledReasonSign(
                  mark: reason.mark,
                  personName: reason.personName,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reason.title,
                      style: typography.cardTitle.copyWith(fontSize: 16),
                    ),
                    if (reason.caption case final caption?)
                      Text(caption, style: typography.cardSubtitle),
                  ],
                ),
              ),
            ],
          ),
          if (reason.reason case final text?) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                text,
                style: typography.body.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: palette.dangerBorder),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.gpp_bad_outlined, size: 18, color: palette.danger),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  reason.validity,
                  style: typography.cardSubtitle.copyWith(
                    color: palette.dangerText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ContractCancelledReasonSign extends StatelessWidget {
  const ContractCancelledReasonSign({
    required this.mark,
    this.personName,
    super.key,
  });

  final ContractCancelledReasonMark mark;
  final String? personName;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return switch (mark) {
      ContractCancelledReasonMark.person => VanepInitialAvatar(
        name: personName ?? '',
        seed: personName ?? '',
        size: reasonMarkSize,
      ),
      ContractCancelledReasonMark.vanep => Container(
        width: reasonMarkSize,
        height: reasonMarkSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.action,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'V',
          style: context.typography.cardTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: palette.onAction,
          ),
        ),
      ),
      ContractCancelledReasonMark.deadline => const ContractCancelledReasonIcon(
        icon: Icons.timer_off_outlined,
      ),
      ContractCancelledReasonMark.seat => const ContractCancelledReasonIcon(
        icon: Icons.event_seat_outlined,
      ),
      ContractCancelledReasonMark.unknown => const ContractCancelledReasonIcon(
        icon: Icons.block,
      ),
    };
  }
}

class ContractCancelledReasonIcon extends StatelessWidget {
  const ContractCancelledReasonIcon({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: reasonMarkSize,
      height: reasonMarkSize,
      decoration: BoxDecoration(
        color: palette.card,
        shape: BoxShape.circle,
        border: Border.all(color: palette.dangerBorder),
      ),
      child: Icon(icon, size: 22, color: palette.danger),
    );
  }
}

class ContractCancelledFooter extends StatelessWidget {
  const ContractCancelledFooter({
    required this.actions,
    required this.onAction,
    super.key,
  });

  final List<ContractCancelledAction> actions;
  final void Function(ContractCancelledAction action) onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, action) in actions.indexed) ...[
            if (index == 0)
              VanepPrimaryButton(
                label: labelOfCancelledAction(l10n, action),
                leadingIcon: iconOfCancelledAction(action),
                onPressed: () => onAction(action),
              )
            else ...[
              const SizedBox(height: 8),
              VanepSecondaryButton(
                label: labelOfCancelledAction(l10n, action),
                icon: iconOfCancelledAction(action),
                onPressed: () => onAction(action),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

VanepTimelineState timelineStateOfCancelledLine(
  ContractCancelledLineMark mark,
) {
  return switch (mark) {
    ContractCancelledLineMark.done => VanepTimelineState.done,
    ContractCancelledLineMark.failed => VanepTimelineState.failed,
    ContractCancelledLineMark.notReached => VanepTimelineState.upcoming,
  };
}

String cancelledLineSemanticsOf(
  AppLocalizations l10n,
  ContractCancelledLineMark mark,
) {
  return switch (mark) {
    ContractCancelledLineMark.done => l10n.contractCancelledStepDoneSemantics,
    ContractCancelledLineMark.failed =>
      l10n.contractCancelledStepFailedSemantics,
    ContractCancelledLineMark.notReached =>
      l10n.contractCancelledStepUpcomingSemantics,
  };
}

IconData iconOfCancelledNextMark(ContractCancelledNextMark mark) {
  return switch (mark) {
    ContractCancelledNextMark.search => Icons.search,
    ContractCancelledNextMark.info => Icons.info_outline,
    ContractCancelledNextMark.quote => Icons.request_quote_outlined,
    ContractCancelledNextMark.vans => Icons.directions_bus_outlined,
    ContractCancelledNextMark.seat => Icons.event_seat_outlined,
    ContractCancelledNextMark.support => Icons.support_agent,
  };
}

String labelOfCancelledAction(
  AppLocalizations l10n,
  ContractCancelledAction action,
) {
  return switch (action) {
    ContractCancelledAction.searchDriver => l10n.contractCancelledSearchDriver,
    ContractCancelledAction.searchDrivers =>
      l10n.contractCancelledSearchDrivers,
    ContractCancelledAction.requestQuote => l10n.contractCancelledRequestQuote,
    ContractCancelledAction.seeVans => l10n.contractCancelledSeeVans,
    ContractCancelledAction.seeNegotiations =>
      l10n.contractCancelledSeeNegotiations,
    ContractCancelledAction.talkToVanep => l10n.contractCancelledTalkToVanep,
  };
}

IconData iconOfCancelledAction(ContractCancelledAction action) {
  return switch (action) {
    ContractCancelledAction.searchDriver ||
    ContractCancelledAction.searchDrivers => Icons.search,
    ContractCancelledAction.requestQuote => Icons.request_quote_outlined,
    ContractCancelledAction.seeVans => Icons.directions_bus_outlined,
    ContractCancelledAction.seeNegotiations => Icons.handshake_outlined,
    ContractCancelledAction.talkToVanep => Icons.support_agent,
  };
}
