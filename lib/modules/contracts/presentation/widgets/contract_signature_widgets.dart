import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

class ContractSignatureCard extends StatelessWidget {
  const ContractSignatureCard({required this.card, super.key});

  final ContractSignatureCardView card;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hoursLeft = card.hoursLeft;
    final trailing = hoursLeft == null
        ? null
        : VanepExpiryChip(label: hoursLeft, isUrgent: card.isUrgent);
    final isWorking = card.mark == ContractSignatureMark.working;
    return switch (card.tone) {
      ContractSignatureCardTone.info => VanepNoticeBanner(
        tone: VanepNoticeTone.info,
        leading: isWorking
            ? CircularProgressIndicator(strokeWidth: 2.2, color: palette.action)
            : null,
        icon: iconOfSignatureMark(card.mark),
        title: card.title,
        message: card.message,
      ),
      ContractSignatureCardTone.attention => VanepNoticeBanner(
        icon: iconOfSignatureMark(card.mark),
        title: card.title,
        message: card.message,
      ),
      ContractSignatureCardTone.neutral ||
      ContractSignatureCardTone.success => VanepCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(
              iconOfSignatureMark(card.mark),
              size: 22,
              color: card.tone == ContractSignatureCardTone.success
                  ? palette.success
                  : palette.warningText,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(card.title, style: context.typography.sectionTitle),
                  if (card.message case final message?)
                    Text(message, style: context.typography.cardSubtitle),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing],
          ],
        ),
      ),
    };
  }
}

IconData iconOfSignatureMark(ContractSignatureMark mark) {
  return switch (mark) {
    ContractSignatureMark.draw => Icons.draw_outlined,
    ContractSignatureMark.hourglass => Icons.hourglass_top,
    ContractSignatureMark.working => Icons.sync,
    ContractSignatureMark.pending => Icons.schedule,
    ContractSignatureMark.taskDone => Icons.task_alt,
    ContractSignatureMark.signed => Icons.check,
    ContractSignatureMark.waiting => Icons.schedule,
    ContractSignatureMark.expired => Icons.timer_off_outlined,
  };
}

class ContractSignatureLines extends StatelessWidget {
  const ContractSignatureLines({required this.lines, super.key});

  final List<ContractSignatureLineView> lines;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepSection(
      title: l10n.contractSignaturesTitle,
      child: VanepCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, line) in lines.indexed) ...[
              if (index > 0) Divider(height: 1, color: context.palette.divider),
              ContractSignatureLine(line: line),
            ],
          ],
        ),
      ),
    );
  }
}

class ContractSignatureLine extends StatelessWidget {
  const ContractSignatureLine({required this.line, super.key});

  final ContractSignatureLineView line;

  @override
  Widget build(BuildContext context) {
    final detail = line.detail;
    final hoursLeft = line.hoursLeft;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ContractSignatureLineMark(mark: line.mark),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.title,
                  style: context.typography.cardTitle.copyWith(fontSize: 14),
                ),
                if (detail != null)
                  Text(detail, style: context.typography.cardSubtitle),
              ],
            ),
          ),
          if (hoursLeft != null) ...[
            const SizedBox(width: 8),
            VanepExpiryChip(label: hoursLeft, isUrgent: line.isUrgent),
          ],
        ],
      ),
    );
  }
}

class ContractSignatureLineMark extends StatelessWidget {
  const ContractSignatureLineMark({required this.mark, super.key});

  final ContractSignatureMark mark;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (surface, ink) = switch (mark) {
      ContractSignatureMark.signed || ContractSignatureMark.taskDone => (
        palette.successSurface,
        palette.success,
      ),
      ContractSignatureMark.waiting => (
        palette.avatarGraySurface,
        palette.avatarGrayText,
      ),
      _ => (palette.warningSurface, palette.warningText),
    };
    return ExcludeSemantics(
      child: Container(
        width: timelineIconMarkerSize,
        height: timelineIconMarkerSize,
        decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
        child: Icon(
          iconOfSignatureMark(mark),
          size: timelineIconSize,
          color: ink,
        ),
      ),
    );
  }
}

class ContractSignatureNote extends StatelessWidget {
  const ContractSignatureNote({required this.note, super.key});

  final ContractSignatureNoteView note;

  @override
  Widget build(BuildContext context) {
    return VanepInlineNote(
      text: note.text,
      icon: switch (note.mark) {
        ContractSignatureNoteMark.info => Icons.info_outline,
        ContractSignatureNoteMark.help => Icons.help_outline,
        ContractSignatureNoteMark.notifications => Icons.notifications_none,
        ContractSignatureNoteMark.route => Icons.airport_shuttle_outlined,
      },
    );
  }
}

// The bottom bar of a contract with a signature: one primary button and/or
// one secondary button under it (D9).
class ContractSignatureFooter extends StatelessWidget {
  const ContractSignatureFooter({
    required this.footer,
    required this.onAction,
    this.isOpening = false,
    super.key,
  });

  final ContractSignatureFooterView footer;
  final void Function(ContractSignatureAction action) onAction;
  final bool isOpening;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final primary = footer.primary;
    final secondary = footer.secondary;
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (primary != null)
            VanepPrimaryButton(
              label: labelOfSignatureAction(l10n, primary),
              leadingIcon: iconOfSignatureAction(primary),
              isLoading:
                  isOpening && primary == ContractSignatureAction.reopenSigning,
              onPressed: () => onAction(primary),
            ),
          if (primary != null && secondary != null) const SizedBox(height: 8),
          if (secondary != null)
            VanepSecondaryButton(
              label: labelOfSignatureAction(l10n, secondary),
              icon: iconOfSignatureAction(secondary),
              isLoading:
                  isOpening &&
                  secondary == ContractSignatureAction.reopenSigning,
              onPressed: () => onAction(secondary),
            ),
        ],
      ),
    );
  }
}

String labelOfSignatureAction(
  AppLocalizations l10n,
  ContractSignatureAction action,
) {
  return switch (action) {
    ContractSignatureAction.review => l10n.contractReviewAndSign,
    ContractSignatureAction.reopenSigning => l10n.contractReopenSigning,
    ContractSignatureAction.refresh => l10n.contractDocumentRefresh,
    ContractSignatureAction.talkToDriver => l10n.contractTalkToDriver,
    ContractSignatureAction.seeVanStudents => l10n.contractSeeVanStudents,
  };
}

IconData? iconOfSignatureAction(ContractSignatureAction action) {
  return switch (action) {
    ContractSignatureAction.review => null,
    ContractSignatureAction.reopenSigning => Icons.open_in_new,
    ContractSignatureAction.refresh => Icons.refresh,
    ContractSignatureAction.talkToDriver => Icons.chat_bubble_outline,
    ContractSignatureAction.seeVanStudents => Icons.airport_shuttle_outlined,
  };
}
