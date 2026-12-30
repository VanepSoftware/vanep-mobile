import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/calendar_days.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/credential_hold.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

bool isUnopenedRequest(DriverServiceRequest request) {
  return request.openedAt == null &&
      driverTurnOf(request) == DriverTurn.newRequest;
}

// What waits for the driver.
class DriverNegotiationCard extends StatelessWidget {
  const DriverNegotiationCard({
    required this.request,
    required this.now,
    required this.onTap,
    super.key,
  });

  final DriverServiceRequest request;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final names = formatRequestChildrenFirstNames(l10n, request);
    final proposal = request.currentProposal;
    final hold = credentialHoldOf(proposal);
    final isNew = isUnopenedRequest(request);
    final hasAdjustment =
        driverTurnOf(request) == DriverTurn.adjustmentRequested;

    return VanepCard(
      onTap: onTap,
      borderColor: isNew ? context.palette.action : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProposalPersonHeader(
            avatar: VanepInitialAvatar(
              name: names,
              seed: request.items.firstOrNull?.dependentToken ?? request.token,
            ),
            name: names,
            subtitle: request.clientFirstName,
            trailing: PendingStatus(request: request, now: now, isNew: isNew),
          ),
          if (hold != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: CredentialHoldChip(hold: hold),
            ),
          ],
          const SizedBox(height: 12),
          ProposalTermsBox(
            lines: [
              if (hasAdjustment && proposal != null)
                for (final adjustment in formatPendingAdjustments(
                  l10n,
                  proposal,
                ))
                  (Icons.tune, adjustment)
              else ...[
                for (final school in findRequestSchools(request))
                  (Icons.school_outlined, school),
                for (final pickup in findPickupNeighborhoods(request))
                  (
                    Icons.location_on_outlined,
                    l10n.negotiationChatPickupIn(pickup),
                  ),
                (
                  Icons.event_outlined,
                  l10n.negotiationChatStartsOn(
                    formatDayAndShortMonth(
                      l10n,
                      proposal?.startsOn ?? request.desiredStartDate,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// "Novo" says enough while there is time; both show when the deadline is near.
class PendingStatus extends StatelessWidget {
  const PendingStatus({
    required this.request,
    required this.now,
    required this.isNew,
    super.key,
  });

  final DriverServiceRequest request;
  final DateTime now;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final deadline = formatPendingDeadline(l10n, request, now);
    final isUrgent =
        calendarDaysBetween(now, driverDeadlineOf(request).toLocal()) <= 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (isNew) const NewRequestMark(),
        if (deadline != null && (!isNew || isUrgent))
          ProposalStatusText(text: deadline),
      ],
    );
  }
}

class NewRequestMark extends StatelessWidget {
  const NewRequestMark({super.key});

  @override
  Widget build(BuildContext context) {
    final color = context.palette.action;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 6),
        Text(
          AppLocalizations.of(context)!.driverProposalsNew,
          style: context.typography.ratingLabel.copyWith(color: color),
        ),
      ],
    );
  }
}

class CredentialHoldChip extends StatelessWidget {
  const CredentialHoldChip({required this.hold, super.key});

  final CredentialHold hold;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return VanepChip(
      label: credentialHoldLabel(AppLocalizations.of(context)!, hold),
      icon: hold.dependsOnDriver ? Icons.error_outline : Icons.hourglass_empty,
      background: hold.dependsOnDriver
          ? palette.warningSurface
          : palette.actionSurface,
      foreground: hold.dependsOnDriver ? palette.warningText : palette.action,
    );
  }
}

// A negotiation in one line, for what does not need the driver now.
VanepMenuItem driverNegotiationMenuItem(
  AppLocalizations l10n, {
  required DriverServiceRequest request,
  required String status,
  required VoidCallback onTap,
  String? subtitle,
}) {
  final names = formatRequestChildrenFirstNames(l10n, request);
  return VanepMenuItem(
    label: names,
    subtitle: subtitle ?? request.clientFirstName,
    leading: VanepInitialAvatar(
      name: names,
      seed: request.items.firstOrNull?.dependentToken ?? request.token,
    ),
    detail: ProposalStatusText(text: status),
    onTap: onTap,
  );
}

class DriverNegotiationsSkeleton extends StatelessWidget {
  const DriverNegotiationsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeletonList(
      count: 2,
      spacing: proposalsCardSpacing,
      buildPlaceholder: (context) => const VanepCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(width: 120, height: 12, uniRadius: 6),
            SizedBox(height: 14),
            Bone(width: double.infinity, height: 64, uniRadius: 10),
            SizedBox(height: 14),
            Bone(width: 180, height: 12, uniRadius: 6),
          ],
        ),
      ),
    );
  }
}
