import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_status_text.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/formatters/documents_summary_labels.dart';
import 'package:vanep_mobile/modules/driver_van_central/domain/entities/van_assistant.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/accepting_students_item.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanCentralActions {
  const VanCentralActions({
    required this.onRegisterVan,
    required this.onOpenVanDetails,
    required this.onOpenServiceAreas,
    required this.onOpenStudents,
    required this.onOpenVanDocuments,
    required this.onOpenAssistants,
    required this.onAcceptingStudentsChanged,
    required this.onOpenComingSoon,
  });

  final VoidCallback onRegisterVan;
  final VoidCallback onOpenVanDetails;
  final VoidCallback onOpenServiceAreas;
  final VoidCallback onOpenStudents;
  final VoidCallback onOpenVanDocuments;
  final VoidCallback onOpenAssistants;
  final ValueChanged<bool> onAcceptingStudentsChanged;
  final ValueChanged<String> onOpenComingSoon;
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
    final students = state.selectedVanOccupancy?.students;
    final assistants = state.assistants?.working.length ?? 0;
    final documentsWarning = documentsRowWarning(
      l10n,
      state.selectedVanDocuments,
    );

    VanepIconBadge badge(IconData icon) =>
        VanepIconBadge(icon: icon, size: 36, tone: VanepIconBadgeTone.neutral);

    VanepMenuItem item(
      String label,
      IconData icon,
      VoidCallback onTap, {
      Widget? detail,
    }) {
      return VanepMenuItem(
        label: label,
        leading: badge(icon),
        detail: detail,
        onTap: onTap,
      );
    }

    VanepMenuItem comingSoonItem(String label, IconData icon) =>
        item(label, icon, () => actions.onOpenComingSoon(label));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanepSection(
          title: l10n.vanCentralOperation,
          muted: true,
          child: VanepMenuCard(
            items: [
              comingSoonItem(l10n.vanCentralRoute, Icons.route_outlined),
              item(
                l10n.vanCentralStudents,
                Icons.groups_outlined,
                actions.onOpenStudents,
                detail: students == null ? null : VanMenuCount(students),
              ),
              comingSoonItem(
                l10n.vanCentralAbsences,
                Icons.event_busy_outlined,
              ),
              comingSoonItem(l10n.vanCentralHistory, Icons.history),
            ],
          ),
        ),
        const SizedBox(height: 24),
        VanepSection(
          title: l10n.vanCentralVan,
          muted: true,
          child: VanepMenuCard(
            items: [
              item(
                l10n.vanCentralDocuments,
                Icons.description_outlined,
                actions.onOpenVanDocuments,
                detail: documentsWarning == null
                    ? null
                    : VanepStatusText(
                        text: documentsWarning,
                        color: context.palette.warningText,
                      ),
              ),
              item(
                l10n.vanCentralAssistants,
                Icons.supervisor_account_outlined,
                actions.onOpenAssistants,
                detail: assistants == 0 ? null : VanMenuCount(assistants),
              ),
              item(
                l10n.vanCentralVanData,
                Icons.photo_camera_outlined,
                actions.onOpenVanDetails,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        VanepSection(
          title: l10n.professionalDataAttendanceSection,
          muted: true,
          child: VanepMenuCard(
            items: [
              ?acceptingStudentsItem(
                context,
                attendance: state.attendance,
                isChanging: state.isChangingAttendance,
                onChanged: actions.onAcceptingStudentsChanged,
                leading: badge(Icons.how_to_reg_outlined),
              ),
              item(
                l10n.vanCentralServiceAreas,
                Icons.map_outlined,
                actions.onOpenServiceAreas,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class VanMenuCount extends StatelessWidget {
  const VanMenuCount(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$count',
      style: context.typography.cardSubtitle.copyWith(
        fontSize: 14,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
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
