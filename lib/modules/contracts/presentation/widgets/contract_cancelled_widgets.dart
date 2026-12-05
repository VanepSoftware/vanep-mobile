import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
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
          subtitle: view.subtitle,
        ),
        const SizedBox(height: 22),
        VanepNoticeBanner(
          tone: VanepNoticeTone.danger,
          icon: Icons.gpp_bad_outlined,
          title: l10n.contractCancelledInvalidTitle,
          message: view.validityMessage,
        ),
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
                    const SizedBox(width: 8),
                    VanepChip(
                      label: l10n.contractStatusCancelled,
                      background: palette.dangerSurface,
                      foreground: palette.danger,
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
          for (final (index, action) in actions.take(2).indexed) ...[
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
