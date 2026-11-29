import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/formatters/van_central_labels.dart';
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
    final occupancy = state.selectedVanOccupancy;
    final assistants = state.assistants;
    final serviceAreas = state.serviceAreas;
    final attendance = state.attendance;

    VanepMenuItem comingSoonItem(String label, IconData icon, String hint) {
      return VanepMenuItem(
        label: label,
        icon: icon,
        subtitle: hint,
        onTap: () => actions.onOpenComingSoon(label),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanCentralSection(
          title: l10n.vanCentralOperation,
          items: [
            comingSoonItem(
              l10n.vanCentralRoute,
              Icons.route_outlined,
              l10n.vanCentralRouteHint,
            ),
            VanepMenuItem(
              label: l10n.vanCentralStudents,
              icon: Icons.groups_outlined,
              subtitle: occupancy == null
                  ? l10n.vanCentralStudentsHint
                  : studentsSummary(l10n, occupancy),
              onTap: actions.onOpenStudents,
            ),
            comingSoonItem(
              l10n.vanCentralAbsences,
              Icons.event_busy_outlined,
              l10n.vanCentralAbsencesHint,
            ),
            comingSoonItem(
              l10n.vanCentralHistory,
              Icons.history,
              l10n.vanCentralHistoryHint,
            ),
          ],
        ),
        const SizedBox(height: 18),
        VanCentralSection(
          title: l10n.vanCentralTeam,
          items: [
            VanepMenuItem(
              label: l10n.vanCentralAssistants,
              icon: Icons.supervisor_account_outlined,
              subtitle: assistants == null
                  ? l10n.vanCentralAssistantsHint
                  : assistantsSummary(l10n, assistants),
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
              subtitle: l10n.vanCentralVanDataHint,
              onTap: actions.onOpenVanDetails,
            ),
            VanepMenuItem(
              label: l10n.vanCentralVanDocuments,
              icon: Icons.description_outlined,
              subtitle: l10n.vanCentralVanDocumentsHint,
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
                subtitle: acceptingStudentsSummary(
                  l10n,
                  attendance: attendance,
                  occupancy: occupancy,
                  capacity: state.selectedVan?.capacity,
                ),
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
              subtitle: serviceAreas == null
                  ? l10n.vanCentralServiceAreasHint
                  : serviceAreasSummary(l10n, serviceAreas),
              onTap: actions.onOpenServiceAreas,
            ),
            if (attendance != null)
              comingSoonItem(
                l10n.vanCentralBasePrice,
                Icons.sell_outlined,
                basePriceSummary(l10n, attendance),
              ),
          ],
        ),
      ],
    );
  }
}

class VanCentralLockedMenus extends StatelessWidget {
  const VanCentralLockedMenus({
    required this.state,
    required this.actions,
    super.key,
  });

  final VanCentralState state;
  final VanCentralActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final serviceAreas = state.serviceAreas;

    VanepMenuItem lockedItem(String label, IconData icon, String hint) {
      return VanepMenuItem(
        label: label,
        icon: icon,
        subtitle: hint,
        enabled: false,
        trailing: Icon(Icons.lock_outline, color: context.palette.textMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanCentralSection(
          title: l10n.vanCentralLockedSection,
          items: [
            lockedItem(
              l10n.vanCentralRoute,
              Icons.route_outlined,
              l10n.vanCentralRouteHint,
            ),
            lockedItem(
              l10n.vanCentralStudents,
              Icons.groups_outlined,
              l10n.vanCentralStudentsHint,
            ),
            lockedItem(
              l10n.vanCentralAssistants,
              Icons.supervisor_account_outlined,
              l10n.vanCentralAssistantsHint,
            ),
            lockedItem(
              l10n.vanCentralVanDocuments,
              Icons.description_outlined,
              l10n.vanCentralVanDocumentsHint,
            ),
          ],
        ),
        const SizedBox(height: 22),
        VanCentralSection(
          title: l10n.vanCentralReadySection,
          items: [
            VanepMenuItem(
              label: l10n.vanCentralServiceAreas,
              icon: Icons.map_outlined,
              subtitle: serviceAreas == null || serviceAreas.isEmpty
                  ? l10n.vanCentralServiceAreasHint
                  : serviceAreasSummary(l10n, serviceAreas),
              onTap: actions.onOpenServiceAreas,
            ),
          ],
        ),
      ],
    );
  }
}
