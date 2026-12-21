import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanCentralActions {
  const VanCentralActions({
    required this.onRegisterVan,
    required this.onOpenVanDetails,
    required this.onOpenServiceAreas,
    required this.onOpenStudents,
    required this.onOpenVanDocuments,
    required this.onOpenAssistants,
    required this.onOpenComingSoon,
    required this.onAcceptingStudentsChanged,
  });

  final VoidCallback onRegisterVan;
  final VoidCallback onOpenVanDetails;
  final VoidCallback onOpenServiceAreas;
  final VoidCallback onOpenStudents;
  final VoidCallback onOpenVanDocuments;
  final VoidCallback onOpenAssistants;
  final ValueChanged<String> onOpenComingSoon;
  final ValueChanged<bool> onAcceptingStudentsChanged;
}

class VanCentralSection extends StatelessWidget {
  const VanCentralSection({
    required this.title,
    required this.items,
    super.key,
  });

  final String title;
  final List<VanepMenuItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: context.typography.sectionTitle),
        const SizedBox(height: 10),
        VanepMenuCard(items: items),
      ],
    );
  }
}

class VanCentralMenus extends StatelessWidget {
  const VanCentralMenus({
    required this.state,
    required this.actions,
    super.key,
  });

  final VanCentralState state;
  final VanCentralActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final attendance = state.attendance;

    VanepMenuItem comingSoonItem(String label, IconData icon) {
      return VanepMenuItem(
        label: label,
        icon: icon,
        onTap: () => actions.onOpenComingSoon(label),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanCentralSection(
          title: l10n.vanCentralOperation,
          items: [
            comingSoonItem(l10n.vanCentralRoute, Icons.route_outlined),
            VanepMenuItem(
              label: l10n.vanCentralStudents,
              icon: Icons.groups_outlined,
              onTap: actions.onOpenStudents,
            ),
            comingSoonItem(l10n.vanCentralAbsences, Icons.event_busy_outlined),
            comingSoonItem(l10n.vanCentralHistory, Icons.history),
          ],
        ),
        const SizedBox(height: 18),
        VanCentralSection(
          title: l10n.vanCentralTeam,
          items: [
            VanepMenuItem(
              label: l10n.vanCentralAssistants,
              icon: Icons.supervisor_account_outlined,
              onTap: actions.onOpenAssistants,
            ),
          ],
        ),
        const SizedBox(height: 18),
        VanCentralSection(
          title: l10n.vanCentralVan,
          items: [
            VanepMenuItem(
              label: l10n.vanCentralVanData,
              icon: Icons.photo_camera_outlined,
              onTap: actions.onOpenVanDetails,
            ),
            VanepMenuItem(
              label: l10n.vanCentralVanDocuments,
              icon: Icons.description_outlined,
              onTap: actions.onOpenVanDocuments,
            ),
          ],
        ),
        const SizedBox(height: 18),
        VanCentralSection(
          title: l10n.vanCentralAttendance,
          items: [
            if (attendance != null && attendance.approved)
              VanepMenuItem(
                label: l10n.vanCentralAccepting,
                icon: Icons.how_to_reg_outlined,
                onTap: state.isChangingAttendance
                    ? null
                    : () => actions.onAcceptingStudentsChanged(
                        !attendance.acceptingStudents,
                      ),
                trailing: Switch(
                  value: attendance.acceptingStudents,
                  activeTrackColor: context.palette.action,
                  onChanged: state.isChangingAttendance
                      ? null
                      : actions.onAcceptingStudentsChanged,
                ),
              ),
            VanepMenuItem(
              label: l10n.vanCentralServiceAreas,
              icon: Icons.map_outlined,
              onTap: actions.onOpenServiceAreas,
            ),
          ],
        ),
      ],
    );
  }
}

class VanCentralNoVanMenus extends StatelessWidget {
  const VanCentralNoVanMenus({required this.actions, super.key});

  final VanCentralActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return VanepMenuCard(
      items: [
        VanepMenuItem(
          label: l10n.vanCentralServiceAreas,
          icon: Icons.map_outlined,
          onTap: actions.onOpenServiceAreas,
        ),
      ],
    );
  }
}
