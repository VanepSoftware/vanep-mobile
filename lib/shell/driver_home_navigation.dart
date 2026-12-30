import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/driver/domain/value_objects/shortcut.dart';
import 'package:vanep_mobile/modules/driver/presentation/navigation/linked_driver_home_navigation.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_assistants_page.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

/// Home navigation of the driver shell: opens documents, registration steps,
/// students and assistants, and leaves the rest on the coming soon page.
class ShellDriverHomeNavigation extends LinkedDriverHomeNavigation {
  const ShellDriverHomeNavigation(
    super.context, {
    required super.destinations,
    required super.onReturn,
    required this.openVanStudents,
    required this.onVanMissing,
  });

  final Future<void> Function(BuildContext context, DriverVan van)
  openVanStudents;
  // The students belong to a van: without one, the driver goes register it.
  final VoidCallback onVanMissing;

  @override
  void openShortcut(Shortcut shortcut) {
    switch (shortcut) {
      case Shortcut.assistants:
        openAssistantsThenRefresh();
      case Shortcut.students:
        openStudentsThenRefresh();
      case Shortcut.route ||
          Shortcut.absences ||
          Shortcut.financial ||
          Shortcut.documents:
        super.openShortcut(shortcut);
    }
  }

  Future<void> openStudentsThenRefresh() async {
    final central = context.read<VanCentralCubit>();
    if (central.state.status != VanCentralStatus.loaded) {
      await central.refresh();
      if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
    }
    final van = central.state.selectedVan;
    if (van == null) return onVanMissing();
    await open((context) => openVanStudents(context, van));
    await central.refresh();
  }

  Future<void> openAssistantsThenRefresh() async {
    final central = context.read<VanCentralCubit>();
    await openVanAssistants(context);
    await central.refresh();
  }
}
