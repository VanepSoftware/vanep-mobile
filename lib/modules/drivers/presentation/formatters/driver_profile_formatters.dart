import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/weekday_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/drivers/domain/failures/driver_failure.dart';

class DriverVehiclePhotoEntry {
  const DriverVehiclePhotoEntry({
    required this.url,
    required this.vanTitle,
    required this.slotLabel,
  });

  final String url;
  final String vanTitle;
  final String slotLabel;
}

String formatVanTitle(AppLocalizations l10n, DriverProfileVehicle vehicle) {
  return l10n.driverProfileVanTitle(
    vehicle.model,
    vehicle.manufactureYear.toString(),
    vehicle.brand,
  );
}

String formatVanDetails(AppLocalizations l10n, DriverProfileVehicle vehicle) {
  return '${l10n.driverProfileVanCapacity(vehicle.capacity)} · ${vehicle.color}';
}

String formatVanModelYear(AppLocalizations l10n, DriverProfileVehicle vehicle) {
  return l10n.driverProfileVanModelYear(vehicle.model, vehicle.manufactureYear);
}

String formatDriverRating(AppLocalizations l10n, double rating) {
  return NumberFormat('0.0', l10n.localeName).format(rating);
}

String driverProfileFailureLabel(AppLocalizations l10n, DriverFailure failure) {
  return switch (failure) {
    NotFoundDriverFailure() => l10n.driverProfileNotFound,
    NetworkDriverFailure() ||
    UnexpectedDriverFailure() => l10n.driverProfileLoadError,
  };
}

String? driverProfileCoverPhotoUrl(DriverProfile profile) {
  for (final vehicle in profile.vehicles) {
    final front = vehicle.photoFrontUrl;
    if (front != null && front.isNotEmpty) return front;
    final side = vehicle.photoSideUrl;
    if (side != null && side.isNotEmpty) return side;
  }
  return null;
}

List<DriverVehiclePhotoEntry> collectDriverVehiclePhotos(
  AppLocalizations l10n,
  DriverProfile profile,
) {
  final photos = <DriverVehiclePhotoEntry>[];
  for (final vehicle in profile.vehicles) {
    final title = formatVanModelYear(l10n, vehicle);
    final front = vehicle.photoFrontUrl;
    if (front != null && front.isNotEmpty) {
      photos.add(
        DriverVehiclePhotoEntry(
          url: front,
          vanTitle: title,
          slotLabel: l10n.driverVanPhotoFront,
        ),
      );
    }
    final side = vehicle.photoSideUrl;
    if (side != null && side.isNotEmpty) {
      photos.add(
        DriverVehiclePhotoEntry(
          url: side,
          vanTitle: title,
          slotLabel: l10n.driverVanPhotoSide,
        ),
      );
    }
  }
  return photos;
}

/// "Seg a sex · 6h às 19h": dias primeiro e horas curtas, como no perfil.
String formatDriverWorkHours(
  AppLocalizations l10n,
  String start,
  String end,
  List<Weekday> days,
) {
  final hours = l10n.driverProfileWorkHoursRange(
    _shortHour(l10n, start),
    _shortHour(l10n, end),
  );
  return days.isEmpty ? hours : '${formatWeekdayList(l10n, days)} · $hours';
}

/// Rounds a rating such as 4.5 to the whole stars it shows.
int ratingStars(double rating) => rating.round().clamp(0, 5);

String _shortHour(AppLocalizations l10n, String time) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(time.trim());
  if (match == null) return time;
  final hour = int.parse(match.group(1)!);
  final minutes = match.group(2)!;
  return minutes == '00'
      ? l10n.driverProfileHourWhole(hour)
      : l10n.driverProfileHourWithMinutes(hour, minutes);
}
