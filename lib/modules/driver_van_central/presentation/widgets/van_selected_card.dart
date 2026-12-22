import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/formatters/van_central_labels.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

class VanSelectedCard extends StatelessWidget {
  const VanSelectedCard({
    required this.van,
    required this.occupancy,
    this.onSwitchVan,
    super.key,
  });

  final DriverVan van;
  final DriverOccupancy? occupancy;
  final VoidCallback? onSwitchVan;

  @override
  Widget build(BuildContext context) {
    final occupancy = this.occupancy;

    return VanepCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VanSelectedHeader(van: van, onSwitchVan: onSwitchVan),
          Divider(height: 1, color: context.palette.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: occupancy == null
                ? const VanOccupancyUnavailable()
                : VanShiftMeters(occupancy: occupancy, capacity: van.capacity),
          ),
        ],
      ),
    );
  }
}

class VanSelectedHeader extends StatelessWidget {
  const VanSelectedHeader({
    required this.van,
    required this.onSwitchVan,
    super.key,
  });

  final DriverVan van;
  final VoidCallback? onSwitchVan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final canSwitch = onSwitchVan != null;
    final content = Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const VanepIconBadge(icon: Icons.airport_shuttle, size: 44),
          const SizedBox(width: 12),
          Expanded(child: VanNameAndPlate(van: van)),
          if (canSwitch) ...[const SizedBox(width: 12), const VanSwitchIcon()],
        ],
      ),
    );
    if (!canSwitch) return content;
    return Semantics(
      button: true,
      label: l10n.vanCentralSwitchVan(van.model, vanPlateLabel(l10n, van)),
      onTap: onSwitchVan,
      excludeSemantics: true,
      child: InkWell(onTap: onSwitchVan, child: content),
    );
  }
}

class VanNameAndPlate extends StatelessWidget {
  const VanNameAndPlate({required this.van, super.key});

  final DriverVan van;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(van.model, style: context.typography.cardTitle),
        const SizedBox(height: 2),
        Text(vanPlateLabel(l10n, van), style: context.typography.cardSubtitle),
      ],
    );
  }
}

class VanSwitchIcon extends StatelessWidget {
  const VanSwitchIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: context.palette.actionSurface,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.unfold_more_rounded, color: context.palette.action),
    );
  }
}

class VanShiftMeters extends StatelessWidget {
  const VanShiftMeters({
    required this.occupancy,
    required this.capacity,
    super.key,
  });

  final DriverOccupancy occupancy;
  final int capacity;

  @override
  Widget build(BuildContext context) {
    return Table(
      columnWidths: const {
        0: IntrinsicColumnWidth(),
        1: FlexColumnWidth(),
        2: IntrinsicColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        for (final (index, shift) in occupancy.visibleShifts.indexed)
          shiftMeterRow(context, shift, topGap: index == 0 ? 0 : 12),
      ],
    );
  }

  TableRow shiftMeterRow(
    BuildContext context,
    ShiftOccupancy shift, {
    required double topGap,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final shiftName = operationShiftLabel(l10n, shift.shift);

    return TableRow(
      children: [
        Padding(
          padding: EdgeInsets.only(top: topGap),
          child: Text(
            shiftName,
            style: context.typography.fieldLabel.copyWith(fontSize: 14),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(12, topGap, 12, 0),
          child: Semantics(
            label: l10n.vanCentralShiftMeterLabel(
              shiftName,
              shift.passengers,
              capacity,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: shift.fillRatioIn(capacity),
                minHeight: 8,
                color: context.palette.action,
                backgroundColor: context.palette.scheduleEmpty,
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: topGap),
          child: Text(
            shiftStatusLabel(l10n, shift, capacity),
            textAlign: TextAlign.end,
            style: context.typography.ratingLabel.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class VanOccupancyUnavailable extends StatelessWidget {
  const VanOccupancyUnavailable({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Text(
      l10n.vanCentralOccupancyUnavailable,
      style: context.typography.cardSubtitle,
    );
  }
}
