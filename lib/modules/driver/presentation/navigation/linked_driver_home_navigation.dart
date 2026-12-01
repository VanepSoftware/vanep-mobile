import 'package:flutter/widgets.dart';

import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/presentation/pages/driver_home_tab.dart';

typedef DriverHomeDestination = Future<void> Function(BuildContext context);

/// Screens the home opens for documents and the registration steps.
class DriverHomeDestinations {
  const DriverHomeDestinations({
    required this.openDocuments,
    required this.openPersonalData,
    required this.openPersonalAddress,
    required this.openVanRegistration,
    required this.openMyVans,
    required this.openServiceAreas,
  });

  final DriverHomeDestination openDocuments;
  final DriverHomeDestination openPersonalData;
  final DriverHomeDestination openPersonalAddress;
  final DriverHomeDestination openVanRegistration;
  final DriverHomeDestination openMyVans;
  final DriverHomeDestination openServiceAreas;

  DriverHomeDestination of(
    RegistrationStep step,
    RegistrationProgress progress,
  ) => switch (step) {
    RegistrationStep.personalData =>
      progress.personalDataGaps.contains(PersonalDataGap.address)
          ? openPersonalAddress
          : openPersonalData,
    RegistrationStep.van => progress.hasVan ? openMyVans : openVanRegistration,
    RegistrationStep.documents => openDocuments,
    RegistrationStep.serviceAreas => openServiceAreas,
  };
}

/// Opens the real screens for documents and the registration steps, and
/// reloads the home when the driver comes back. The rest is still pending.
class LinkedDriverHomeNavigation extends PendingDriverHomeNavigation {
  const LinkedDriverHomeNavigation(
    super.context, {
    required this.destinations,
    required this.onReturn,
  });

  final DriverHomeDestinations destinations;
  final Future<void> Function() onReturn;

  @override
  void openShortcut(Shortcut shortcut) => shortcut == Shortcut.documents
      ? open(destinations.openDocuments)
      : super.openShortcut(shortcut);

  @override
  void openRegistrationStep(
    RegistrationStep step,
    RegistrationProgress progress,
  ) => open(destinations.of(step, progress));

  Future<void> open(DriverHomeDestination destination) async {
    await destination(context);
    if (!context.mounted) return;
    await onReturn();
  }
}
