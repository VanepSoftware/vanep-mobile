import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_info_row.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signed_view.dart';

const double signedSectionSpacing = 22;

class ContractSignedBody extends StatelessWidget {
  const ContractSignedBody({
    required this.view,
    required this.onOpenPdf,
    super.key,
  });

  final ContractSignedView view;
  final VoidCallback onOpenPdf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isSignedPdf = view.signedPdfVersion != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        VanepOutcomeHeader(
          icon: Icons.task_alt,
          tone: VanepOutcomeTone.success,
          title: l10n.contractSignedTitle,
        ),
        const SizedBox(height: signedSectionSpacing),
        ContractSignedStartCard(view: view),
        const SizedBox(height: signedSectionSpacing),
        VanepSection(
          title: view.partyTitle,
          child: VanepCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                VanepInitialAvatar(name: view.partyName, seed: view.partyName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(view.partyName, style: context.typography.cardTitle),
                      if (view.partyCaption case final caption?)
                        Text(caption, style: context.typography.cardSubtitle),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: signedSectionSpacing),
        VanepSection(
          title: l10n.contractSignaturesTitle,
          child: VanepCard(
            child: VanepTimeline(
              marker: VanepTimelineMarker.icon,
              entries: [
                for (final step in view.steps)
                  VanepTimelineEntry(
                    label: step.label,
                    detail: step.detail,
                    state: VanepTimelineState.done,
                    semanticLabel: l10n.contractCancelledStepDoneSemantics,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: signedSectionSpacing),
        VanepSection(
          title: l10n.contractDetailTitle,
          child: VanepCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VanepMenuTile(
                  item: VanepMenuItem(
                    label: isSignedPdf
                        ? l10n.contractSignedPdfRow
                        : l10n.contractFullPdfRow,
                    subtitle: isSignedPdf
                        ? l10n.contractSignedPdfRowHint
                        : null,
                    icon: isSignedPdf
                        ? Icons.verified_outlined
                        : Icons.picture_as_pdf_outlined,
                    onTap: onOpenPdf,
                  ),
                ),
                Divider(height: 1, color: context.palette.divider),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final row in view.overviewRows)
                        VanepInfoRow(label: row.label, values: row.values),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ContractSignedStartCard extends StatelessWidget {
  const ContractSignedStartCard({required this.view, super.key});

  final ContractSignedView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return VanepCard(
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 56,
              height: 60,
              decoration: BoxDecoration(
                color: palette.successSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    view.startMonth.toUpperCase(),
                    style: context.typography.cardSubtitle.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: palette.success,
                    ),
                  ),
                  Text(view.startDay, style: context.typography.heading),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.contractSignedStartTitle,
                  style: context.typography.cardSubtitle,
                ),
                Text(view.startDate, style: context.typography.cardTitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractSignedFooter extends StatelessWidget {
  const ContractSignedFooter({
    required this.primaryAction,
    required this.onAction,
    required this.onViewFullContract,
    super.key,
  });

  final ContractSignedAction primaryAction;
  final void Function(ContractSignedAction action) onAction;
  final VoidCallback onViewFullContract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VanepPrimaryButton(
            label: labelOfSignedAction(l10n, primaryAction),
            leadingIcon: iconOfSignedAction(primaryAction),
            onPressed: () => onAction(primaryAction),
          ),
          const SizedBox(height: 8),
          Center(
            child: VanepLinkButton(
              label: l10n.contractSignedViewFullContract,
              leadingIcon: Icons.description_outlined,
              onPressed: onViewFullContract,
            ),
          ),
        ],
      ),
    );
  }
}

String labelOfSignedAction(AppLocalizations l10n, ContractSignedAction action) {
  return switch (action) {
    ContractSignedAction.talkToDriver => l10n.contractTalkToDriver,
    ContractSignedAction.seeVanStudents => l10n.contractSeeVanStudents,
  };
}

IconData iconOfSignedAction(ContractSignedAction action) {
  return switch (action) {
    ContractSignedAction.talkToDriver => Icons.chat_bubble_outline,
    ContractSignedAction.seeVanStudents => Icons.airport_shuttle_outlined,
  };
}
