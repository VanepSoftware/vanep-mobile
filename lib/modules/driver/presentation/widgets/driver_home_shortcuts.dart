import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/domain/usecases/driver_home_rules.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_primitives.dart';

const driverShortcutsPerRow = 3;

class DriverHomeShortcuts extends StatelessWidget {
  const DriverHomeShortcuts({
    super.key,
    required this.data,
    required this.rules,
    required this.onOpen,
  });

  final DriverHomeData data;
  final DriverHomeRules rules;
  final ValueChanged<Shortcut> onOpen;

  List<(Shortcut, String, IconData)> items(BuildContext context) => [
    (
      Shortcut.students,
      AppLocalizations.of(context)!.driverHomeStudents,
      Icons.groups_outlined,
    ),
    (
      Shortcut.route,
      AppLocalizations.of(context)!.driverHomeRoute,
      Icons.route_outlined,
    ),
    (
      Shortcut.absences,
      AppLocalizations.of(context)!.driverHomeAbsences,
      Icons.event_busy_outlined,
    ),
    (
      Shortcut.financial,
      AppLocalizations.of(context)!.driverHomeFinancial,
      Icons.receipt_long_outlined,
    ),
    (
      Shortcut.assistants,
      AppLocalizations.of(context)!.driverHomeAssistants,
      Icons.supervisor_account_outlined,
    ),
    (
      Shortcut.documents,
      AppLocalizations.of(context)!.driverHomeDocumentsShortcut,
      Icons.description_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shortcuts = items(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DriverSectionHeader(title: l10n.driverHomeShortcutsTitle),
        const SizedBox(height: 10),
        for (
          var rowStart = 0;
          rowStart < shortcuts.length;
          rowStart += driverShortcutsPerRow
        ) ...[
          if (rowStart > 0) const SizedBox(height: 10),
          // Every tile of the row is as tall as the one with the longest label.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (column, (shortcut, label, icon))
                    in shortcuts
                        .skip(rowStart)
                        .take(driverShortcutsPerRow)
                        .indexed) ...[
                  if (column > 0) const SizedBox(width: 10),
                  Expanded(
                    child: DriverShortcutTileButton(
                      label: label,
                      icon: icon,
                      enabled: rules.shortcutEnabled(data, shortcut),
                      onTap: () => onOpen(shortcut),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class DriverShortcutTileButton extends StatelessWidget {
  const DriverShortcutTileButton({
    required this.label,
    required this.icon,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1.0 : 0.48,
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: context.palette.card,
        foregroundColor: context.palette.textPrimary,
        disabledForegroundColor: context.palette.textPrimary,
        disabledBackgroundColor: context.palette.card,
        side: BorderSide(color: context.palette.cardBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DriverHomeTokens.radiusMd),
        ),
        padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
        // Keeps the icons of a row aligned when only some labels wrap.
        alignment: Alignment.topCenter,
      ),
      onPressed: enabled ? onTap : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 74),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.palette.iconSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: context.palette.textPrimary),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.palette.textPrimary,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
