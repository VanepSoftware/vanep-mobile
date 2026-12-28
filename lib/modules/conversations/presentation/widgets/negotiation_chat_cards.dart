import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/core/ui/vanep_expiry_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/conversation_labels.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/negotiation_chat_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_history.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_acceptance.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const negotiationCardSpacing = 12.0;

const negotiationCardMaxWidth = 320.0;

const negotiationCardWidthFactor = 0.82;

const negotiationCardRadius = 14.0;

const supersededVersionOpacity = 0.6;

class NegotiationChatCard extends StatelessWidget {
  const NegotiationChatCard({
    required this.icon,
    required this.title,
    required this.at,
    required this.sentByViewer,
    required this.children,
    this.trailing,
    this.isHighlighted = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final DateTime at;
  final bool sentByViewer;
  final List<Widget> children;
  final Widget? trailing;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final isTinted = sentByViewer || isHighlighted;
    final maxWidth =
        MediaQuery.sizeOf(context).width * negotiationCardWidthFactor;
    return Align(
      alignment: sentByViewer ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth < negotiationCardMaxWidth
              ? maxWidth
              : negotiationCardMaxWidth,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: sentByViewer
                ? context.palette.actionTint
                : context.palette.card,
            borderRadius: BorderRadius.circular(negotiationCardRadius),
            border: Border.all(
              color: isTinted
                  ? context.palette.actionBorder
                  : context.palette.cardBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isTinted
                          ? context.palette.actionBorder
                          : context.palette.divider,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: context.palette.action),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: context.typography.cardTitle.copyWith(
                          fontSize: 14,
                        ),
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing,
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...children,
                    const SizedBox(height: 6),
                    Text(
                      formatConversationTime(at),
                      textAlign: TextAlign.end,
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NegotiationCardLine extends StatelessWidget {
  const NegotiationCardLine({
    required this.text,
    this.icon,
    this.isStrong = false,
    super.key,
  });

  final String text;
  final IconData? icon;
  final bool isStrong;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: context.palette.textSecondary),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              text,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.textPrimary,
                fontWeight: isStrong ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NegotiationRequestCard extends StatelessWidget {
  const NegotiationRequestCard({
    required this.request,
    required this.at,
    required this.today,
    required this.sentByViewer,
    super.key,
  });

  final ServiceRequest request;
  final DateTime at;
  final DateTime today;
  final bool sentByViewer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final neighborhoods = {
      for (final item in request.items) ?item.pickupNeighborhood,
    };
    return NegotiationChatCard(
      icon: Icons.send_outlined,
      title: l10n.negotiationHistoryRequestSent,
      at: at,
      sentByViewer: sentByViewer,
      children: [
        for (final item in request.items) ...[
          NegotiationCardLine(
            icon: Icons.person_outline,
            text: formatRequestChild(l10n, item, today),
            isStrong: true,
          ),
          if (formatRequestSchool(l10n, item) case final school?)
            NegotiationCardLine(icon: Icons.school_outlined, text: school),
          for (final days in formatRequestDays(l10n, item.days))
            NegotiationCardLine(icon: Icons.event_repeat, text: days),
          const SizedBox(height: 4),
        ],
        NegotiationCardLine(
          icon: Icons.event_outlined,
          text: l10n.negotiationChatStartsOn(
            formatCalendarDate(l10n, request.desiredStartDate),
          ),
        ),
        for (final neighborhood in neighborhoods)
          NegotiationCardLine(
            icon: Icons.location_on_outlined,
            text: l10n.negotiationChatPickupIn(neighborhood),
          ),
      ],
    );
  }
}

class NegotiationVersionCard extends StatelessWidget {
  const NegotiationVersionCard({
    required this.proposal,
    required this.at,
    required this.sentByViewer,
    this.onSeeProposal,
    this.onAccept,
    super.key,
  });

  final Proposal proposal;
  final DateTime at;
  final bool sentByViewer;
  final VoidCallback? onSeeProposal;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isCurrent = proposal.status == ProposalStatus.sent;
    final onSeeProposal = this.onSeeProposal;
    final onAccept = this.onAccept;
    final card = NegotiationChatCard(
      icon: Icons.request_quote_outlined,
      title: l10n.negotiationChatVersion(proposal.version),
      at: at,
      sentByViewer: sentByViewer,
      isHighlighted: isCurrent,
      trailing: isCurrent
          ? VanepCurrentDot(
              isCurrent: true,
              semanticLabel: l10n.negotiationHistoryCurrent,
            )
          : Text(
              proposalStatusLabel(l10n, proposal.status),
              style: context.typography.cardSubtitle.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
      children: [
        VanepInstallmentPrice(
          amountCents: proposal.installmentAmountCents,
          installments: proposal.installments,
          amountStyle: context.typography.heading.copyWith(
            fontSize: isCurrent ? 22 : 18,
          ),
          countStyle: context.typography.cardSubtitle.copyWith(
            fontSize: isCurrent ? 14 : 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          formatMoney(l10n, proposal.totalAmountCents),
          style: context.typography.cardSubtitle,
        ),
        const SizedBox(height: 4),
        NegotiationCardLine(text: l10n.negotiationChatDueDay(proposal.dueDay)),
        if (isCurrent) ...[
          NegotiationCardLine(
            text: formatCalendarRange(l10n, proposal.startsOn, proposal.endsOn),
          ),
          NegotiationCardLine(
            text: l10n.proposalDetailExpiresOn(
              formatDayAndMonth(l10n, proposal.validUntil),
            ),
          ),
        ],
        if (onSeeProposal != null || onAccept != null) ...[
          const SizedBox(height: 10),
          NegotiationProposalButtons(
            proposal: proposal,
            onSeeProposal: onSeeProposal,
            onAccept: onAccept,
          ),
        ],
      ],
    );
    if (proposal.status != ProposalStatus.superseded) return card;
    return Opacity(opacity: supersededVersionOpacity, child: card);
  }
}

class NegotiationProposalButtons extends StatelessWidget {
  const NegotiationProposalButtons({
    required this.proposal,
    this.onSeeProposal,
    this.onAccept,
    super.key,
  });

  final Proposal proposal;
  final VoidCallback? onSeeProposal;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        if (onSeeProposal != null)
          Expanded(
            child: VanepSecondaryButton(
              label: l10n.clientProposalsSeeProposal,
              onPressed: onSeeProposal,
            ),
          ),
        if (onSeeProposal != null && onAccept != null) const SizedBox(width: 8),
        if (onAccept != null)
          Expanded(
            child: VanepPrimaryButton(
              label: l10n.proposalDetailAccept,
              onPressed: proposal.canBeAccepted ? onAccept : null,
            ),
          ),
      ],
    );
  }
}

class NegotiationKeptCard extends StatelessWidget {
  const NegotiationKeptCard({
    required this.proposal,
    required this.at,
    required this.today,
    required this.sentByViewer,
    this.onSeeProposal,
    this.onAccept,
    super.key,
  });

  final Proposal proposal;
  final DateTime at;
  final DateTime today;
  final bool sentByViewer;
  final VoidCallback? onSeeProposal;
  final VoidCallback? onAccept;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final deadlineColor = isKeptProposalExpiryUrgent(today, proposal.validUntil)
        ? context.palette.warningText
        : context.palette.textSecondary;
    return NegotiationChatCard(
      icon: Icons.check_circle_outline,
      title: sentByViewer
          ? l10n.negotiationChatKeptByViewer(proposal.version)
          : l10n.negotiationChatKept,
      at: at,
      sentByViewer: sentByViewer,
      isHighlighted: !sentByViewer,
      trailing: sentByViewer
          ? null
          : Text(
              l10n.proposalDetailVersion(proposal.version),
              style: context.typography.cardSubtitle,
            ),
      children: [
        VanepInstallmentPrice(
          amountCents: proposal.installmentAmountCents,
          installments: proposal.installments,
          amountStyle: context.typography.heading.copyWith(fontSize: 22),
          countStyle: context.typography.cardSubtitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (!sentByViewer)
          NegotiationCardLine(
            text: l10n.negotiationChatDueDay(proposal.dueDay),
          ),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.schedule, size: 17, color: deadlineColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.proposalDetailExpiresOn(
                  formatDayAndMonth(l10n, proposal.validUntil),
                ),
                style: context.typography.cardSubtitle.copyWith(
                  color: deadlineColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (onSeeProposal != null || onAccept != null) ...[
          const SizedBox(height: 10),
          NegotiationProposalButtons(
            proposal: proposal,
            onSeeProposal: onSeeProposal,
            onAccept: onAccept,
          ),
        ],
      ],
    );
  }
}

class NegotiationAdjustmentCard extends StatelessWidget {
  const NegotiationAdjustmentCard({
    required this.event,
    required this.sentByViewer,
    this.onNewVersion,
    this.onKeep,
    super.key,
  });

  final AdjustmentRequestedEvent event;
  final bool sentByViewer;
  final VoidCallback? onNewVersion;
  final VoidCallback? onKeep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final field = adjustmentFieldLabel(l10n, event.field);
    final suggestion = formatAdjustmentSuggestion(l10n, event.suggestion);
    final note = event.note?.trim() ?? '';
    return NegotiationChatCard(
      icon: Icons.tune,
      title: l10n.negotiationChatAdjustmentTitle,
      at: event.at,
      sentByViewer: sentByViewer,
      trailing: event.isAnswered
          ? VanepChip(
              label: l10n.negotiationChatAnswered,
              icon: Icons.check,
              background: context.palette.avatarGraySurface,
              foreground: context.palette.avatarGrayText,
            )
          : null,
      children: [
        NegotiationCardLine(
          text: suggestion == null
              ? field
              : l10n.negotiationChatSuggestion(field, suggestion),
          isStrong: true,
        ),
        if (note.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              note,
              style: context.typography.cardSubtitle.copyWith(
                color: context.palette.textPrimary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        if (onKeep != null || onNewVersion != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              if (onKeep != null)
                Expanded(
                  child: VanepSecondaryButton(
                    label: l10n.driverAdjustmentKeepCurrent,
                    onPressed: onKeep,
                  ),
                ),
              if (onKeep != null && onNewVersion != null)
                const SizedBox(width: 8),
              if (onNewVersion != null)
                Expanded(
                  child: VanepPrimaryButton(
                    label: l10n.driverProposalsNewVersion,
                    onPressed: onNewVersion,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class NegotiationNotice extends StatelessWidget {
  const NegotiationNotice({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: context.palette.textSecondary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: context.typography.cardSubtitle.copyWith(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatDayDivider extends StatelessWidget {
  const ChatDayDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: context.palette.surface,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: context.typography.cardSubtitle.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class OpenProposalBanner extends StatelessWidget {
  const OpenProposalBanner({
    required this.proposal,
    required this.onSee,
    super.key,
  });

  final Proposal proposal;
  final VoidCallback onSee;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: context.palette.actionTint,
      shape: Border(
        top: BorderSide(color: context.palette.divider),
        bottom: BorderSide(color: context.palette.actionBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Icon(
              Icons.request_quote_outlined,
              size: 20,
              color: context.palette.action,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                formatOpenProposalBanner(l10n, proposal),
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(onPressed: onSee, child: Text(l10n.negotiationChatSee)),
          ],
        ),
      ),
    );
  }
}

class NegotiationLoadFailedBanner extends StatelessWidget {
  const NegotiationLoadFailedBanner({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: context.palette.warningSurfaceSoft,
      shape: Border(
        top: BorderSide(color: context.palette.divider),
        bottom: BorderSide(color: context.palette.warningBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 20, color: context.palette.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.negotiationChatLoadError,
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.warningText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(onPressed: onRetry, child: Text(l10n.conversationRetry)),
          ],
        ),
      ),
    );
  }
}

class AdjustmentRequestedBanner extends StatelessWidget {
  const AdjustmentRequestedBanner({required this.onRespond, super.key});

  final VoidCallback onRespond;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: context.palette.warningSurfaceSoft,
      shape: Border(
        top: BorderSide(color: context.palette.divider),
        bottom: BorderSide(color: context.palette.warningBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
        child: Row(
          children: [
            Icon(Icons.tune, size: 20, color: context.palette.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.driverProposalsAdjustmentRequested,
                style: context.typography.cardSubtitle.copyWith(
                  color: context.palette.warningText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: onRespond,
              child: Text(l10n.negotiationChatRespond),
            ),
          ],
        ),
      ),
    );
  }
}
