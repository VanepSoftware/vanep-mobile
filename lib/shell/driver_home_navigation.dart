import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/driver/domain/value_objects/shortcut.dart';
import 'package:vanep_mobile/modules/driver/presentation/navigation/linked_driver_home_navigation.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_assistants_page.dart';

/// Home navigation of the driver shell: opens documents, registration steps,
/// and assistants, and leaves the rest on the coming soon page.
class ShellDriverHomeNavigation extends LinkedDriverHomeNavigation {
  const ShellDriverHomeNavigation(
    super.context, {
    required super.destinations,
    required super.onReturn,
  });

  @override
  void openShortcut(Shortcut shortcut) {
    if (shortcut == Shortcut.assistants) {
      openAssistantsThenRefresh();
      return;
    }
    super.openShortcut(shortcut);
  }

  Future<void> openAssistantsThenRefresh() async {
    final central = context.read<VanCentralCubit>();
    await openVanAssistants(context);
    await central.refresh();
  }
}
