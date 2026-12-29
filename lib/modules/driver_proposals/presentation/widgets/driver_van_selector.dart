import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

// The van of the proposal, with its free seats in the shifts of the request.
// It opens the other vans; a blocked one leads to its documents.
class DriverVanSelector extends StatefulWidget {
  const DriverVanSelector({
    required this.options,
    required this.chosen,
    required this.onChoose,
    required this.onResolve,
    this.confirmsSeats = false,
    super.key,
  });

  final List<VanOption> options;
  final VanOption? chosen;
  final ValueChanged<DriverVan> onChoose;
  final ValueChanged<DriverVan> onResolve;

  // Also says when there are enough seats, not only when they are missing.
  final bool confirmsSeats;

  @override
  State<DriverVanSelector> createState() => DriverVanSelectorState();
}

class DriverVanSelectorState extends State<DriverVanSelector> {
  final MenuController menu = MenuController();
  bool isOpen = false;

  void toggle() => menu.isOpen ? menu.close() : menu.open();

  void choose(VanOption option) {
    menu.close();
    if (option.canOffer) {
      widget.onChoose(option.van);
    } else {
      widget.onResolve(option.van);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final chosen = widget.chosen;
    final hasEnoughSeats = chosen?.hasEnoughSeats;
    return LayoutBuilder(
      builder: (context, constraints) => MenuAnchor(
        controller: menu,
        alignmentOffset: const Offset(0, 6),
        onOpen: () => setState(() => isOpen = true),
        onClose: () => setState(() => isOpen = false),
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(palette.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: WidgetStatePropertyAll(palette.shadow),
          elevation: const WidgetStatePropertyAll(8),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
              side: BorderSide(color: palette.cardBorder),
            ),
          ),
        ),
        menuChildren: [
          SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, option) in widget.options.indexed) ...[
                  if (index > 0) Divider(height: 1, color: palette.divider),
                  DriverVanOptionTile(
                    option: option,
                    isSelected: option.van.token == chosen?.van.token,
                    onTap: () => choose(option),
                  ),
                ],
              ],
            ),
          ),
        ],
        builder: (context, controller, child) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
          ),
          // In the foreground so the seats do not paint over the border.
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
            border: Border.all(
              color: isOpen ? palette.action : palette.cardBorder,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ChosenVanButton(van: chosen?.van, isOpen: isOpen, onTap: toggle),
              if (chosen != null) ...[
                Divider(height: 1, color: palette.divider),
                VanSeatsStrip(
                  capacity: chosen.van.capacity,
                  seats: chosen.seats,
                ),
                for (final issue in chosen.blockingIssues) ...[
                  Divider(height: 1, color: palette.divider),
                  VanSelectorVerdict(
                    icon: Icons.error_outline,
                    text: formatCredentialIssue(context, issue),
                    color: palette.dangerText,
                  ),
                ],
              ],
              if (hasEnoughSeats != null &&
                  (widget.confirmsSeats || !hasEnoughSeats)) ...[
                Divider(height: 1, color: palette.divider),
                SeatsVerdict(hasEnoughSeats: hasEnoughSeats),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String formatCredentialIssue(BuildContext context, CredentialIssue issue) {
  return documentSituationLabel(
    AppLocalizations.of(context)!,
    issue.type,
    issue.situation,
  );
}

class ChosenVanButton extends StatelessWidget {
  const ChosenVanButton({
    required this.van,
    required this.isOpen,
    required this.onTap,
    super.key,
  });

  final DriverVan? van;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final van = this.van;
    return Semantics(
      button: true,
      expanded: isOpen,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.airport_shuttle,
                  size: 20,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    van == null
                        ? l10n.proposalComposerChooseVan
                        : l10n.proposalComposerVanName(van.model, van.plate),
                    style: context.typography.fieldValue.copyWith(
                      color: van == null ? palette.textMuted : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isOpen ? Icons.expand_less : Icons.expand_more,
                  size: 22,
                  color: palette.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// "16 lugares · Tarde: 4 vagas".
class VanSeatsStrip extends StatelessWidget {
  const VanSeatsStrip({required this.capacity, required this.seats, super.key});

  final int capacity;
  final List<ShiftSeats> seats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    return ColoredBox(
      color: palette.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.event_seat_outlined, size: 18, color: palette.textMuted),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                [
                  l10n.driverProfileVanCapacity(capacity),
                  for (final shift in seats) formatShiftVacancies(l10n, shift),
                ].join('  ·  '),
                style: context.typography.cardSubtitle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SeatsVerdict extends StatelessWidget {
  const SeatsVerdict({required this.hasEnoughSeats, super.key});

  final bool hasEnoughSeats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanSelectorVerdict(
      icon: hasEnoughSeats ? Icons.check_circle_outline : Icons.error_outline,
      text: hasEnoughSeats
          ? l10n.driverRequestEnoughSeats
          : l10n.driverRequestNotEnoughSeats,
      color: hasEnoughSeats
          ? context.palette.success
          : context.palette.warningText,
    );
  }
}

class VanSelectorVerdict extends StatelessWidget {
  const VanSelectorVerdict({
    required this.icon,
    required this.text,
    required this.color,
    super.key,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: context.typography.ratingLabel.copyWith(
                fontSize: 14,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DriverVanOptionTile extends StatelessWidget {
  const DriverVanOptionTile({
    required this.option,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final VanOption option;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final van = option.van;
    final isBlocked = !option.canOffer;
    final iconColor = isBlocked
        ? palette.textMuted
        : isSelected
        ? palette.action
        : palette.textSecondary;
    return Semantics(
      inMutuallyExclusiveGroup: !isBlocked,
      checked: isBlocked ? null : isSelected,
      button: isBlocked,
      onTapHint: isBlocked ? l10n.proposalComposerVanResolve : null,
      child: Material(
        color: isSelected ? palette.actionSurface : Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.airport_shuttle, size: 22, color: iconColor),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.proposalComposerVanName(van.model, van.plate),
                          style: context.typography.sectionTitle.copyWith(
                            color: isBlocked ? palette.textMuted : null,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (isBlocked)
                          for (final issue in option.blockingIssues)
                            VanIssueLine(issue: issue)
                        else
                          Text(
                            option.seats.isEmpty
                                ? l10n.driverProfileVanCapacity(van.capacity)
                                : [
                                    for (final shift in option.seats)
                                      formatShiftVacancies(l10n, shift),
                                  ].join(' · '),
                            style: context.typography.cardSubtitle,
                          ),
                      ],
                    ),
                  ),
                  if (isBlocked)
                    Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: palette.textMuted,
                    )
                  else if (isSelected)
                    Icon(Icons.check, size: 22, color: palette.action),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class VanIssueLine extends StatelessWidget {
  const VanIssueLine({required this.issue, super.key});

  final CredentialIssue issue;

  @override
  Widget build(BuildContext context) {
    final color = context.palette.dangerText;
    return Row(
      children: [
        Icon(Icons.error, size: 15, color: color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            formatCredentialIssue(context, issue),
            style: context.typography.ratingLabel.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
