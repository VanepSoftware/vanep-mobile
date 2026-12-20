import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/driver_occupancy.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

export 'package:vanep_mobile/core/formatters/schedule_labels.dart';

String vanPillLabel(AppLocalizations l10n, DriverVan van) =>
    l10n.vanCentralVanPill(van.model, van.plate);

String vanTitleLabel(AppLocalizations l10n, DriverVan van) =>
    l10n.vanCentralVanTitle(van.model, van.manufactureYear);

String shiftStatusLabel(
  AppLocalizations l10n,
  ShiftOccupancy occupancy,
  int capacity,
) {
  return occupancy.isFullIn(capacity)
      ? l10n.vanCentralShiftFull
      : l10n.vanCentralShiftVacancies(occupancy.vacanciesIn(capacity));
}

String assistantsSummary(AppLocalizations l10n, List<VanAssistant> team) {
  final parts = [
    for (final assistant in team.working) assistant.name.split(' ').first,
    if (team.pendingCount > 0)
      l10n.vanCentralAssistantsPending(team.pendingCount),
  ];
  return parts.isEmpty ? l10n.vanCentralAssistantsNone : parts.join(' · ');
}
