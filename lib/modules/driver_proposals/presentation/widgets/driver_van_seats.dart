import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class DriverShiftSeatsSections extends StatelessWidget {
  const DriverShiftSeatsSections({required this.seats, super.key});

  final List<ShiftSeats> seats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final shift in seats) ...[
          if (shift != seats.first)
            const SizedBox(height: detailSectionSpacing),
          DetailSection(
            title: l10n.driverSeatsShiftTitle(
              operationShiftLabel(l10n, shift.shift),
            ),
            child: DriverShiftSeatsCard(seats: shift),
          ),
        ],
      ],
    );
  }
}

class DriverShiftSeatsCard extends StatelessWidget {
  const DriverShiftSeatsCard({required this.seats, super.key});

  final ShiftSeats seats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final van = seats.van;
    final overCapacity = formatOverCapacity(l10n, seats);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                van == null ? '' : formatVanAndPlate(van),
                style: context.typography.ratingLabel.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              formatShiftOccupancy(l10n, seats),
              style: context.typography.ratingLabel.copyWith(
                color: seats.vacancies > 0 && !seats.exceedsCapacity
                    ? context.palette.success
                    : context.palette.warningText,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DriverSeatsMeter(seats: seats),
        if (overCapacity != null) ...[
          const SizedBox(height: 8),
          Text(
            overCapacity,
            style: context.typography.cardSubtitle.copyWith(
              color: context.palette.warningText,
            ),
          ),
        ],
      ],
    );
  }
}

class DriverSeatsMeter extends StatelessWidget {
  const DriverSeatsMeter({required this.seats, super.key});

  final ShiftSeats seats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final capacity = seats.capacity < 1 ? 1 : seats.capacity;
    final taken = seats.passengers.clamp(0, capacity);
    final added = (seats.requested ?? 0).clamp(0, capacity - taken);
    final free = capacity - taken - added;
    return Semantics(
      container: true,
      label: l10n.driverSeatsMeterLabel(
        operationShiftLabel(l10n, seats.shift),
        seats.passengers,
        seats.capacity,
        seats.requested ?? 0,
      ),
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 10,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (taken > 0)
                Expanded(
                  flex: taken,
                  child: ColoredBox(color: VanepColors.brandNavy),
                ),
              if (added > 0)
                Expanded(
                  flex: added,
                  child: ColoredBox(color: VanepColors.brandSheen),
                ),
              if (free > 0)
                Expanded(
                  flex: free,
                  child: ColoredBox(color: context.palette.divider),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverVanSeatsStrip extends StatelessWidget {
  const DriverVanSeatsStrip({
    required this.capacity,
    required this.seats,
    super.key,
  });

  final int capacity;

  final List<ShiftSeats> seats;

  List<InlineSpan> spansOf(BuildContext context, ShiftSeats shift) {
    final l10n = AppLocalizations.of(context)!;
    final text = formatShiftVacancies(l10n, shift);
    if (shift.vacancies > 0) return [TextSpan(text: text)];
    final full = formatVacancies(l10n, shift);
    return [
      TextSpan(text: text.substring(0, text.length - full.length)),
      TextSpan(
        text: full,
        style: TextStyle(
          color: context.palette.dangerText,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ColoredBox(
      color: context.palette.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(
              Icons.event_seat_outlined,
              size: 18,
              color: context.palette.textMuted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: l10n.driverProfileVanCapacity(capacity)),
                    for (final shift in seats) ...[
                      TextSpan(
                        text: '  ·  ',
                        style: TextStyle(color: context.palette.textMuted),
                      ),
                      ...spansOf(context, shift),
                    ],
                  ],
                ),
                style: context.typography.cardSubtitle.copyWith(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
