import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';

Future<T?> showVanepSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool enableDrag = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    enableDrag: enableDrag,
    backgroundColor: context.palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: builder,
  );
}

class VanepSheetLayout extends StatelessWidget {
  const VanepSheetLayout({
    required this.title,
    required this.children,
    required this.secondaryLabel,
    required this.onSecondary,
    required this.primaryLabel,
    required this.onPrimary,
    this.subtitle,
    this.primaryIcon,
    this.isPrimaryLoading = false,
    this.isPrimaryDestructive = false,
    this.showsClose = false,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final IconData? primaryIcon;
  final bool isPrimaryLoading;
  final bool isPrimaryDestructive;
  final bool showsClose;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            if (showsClose) ...[
              const SizedBox(height: 8),
              VanepSheetHeader(title: title),
            ] else ...[
              const SizedBox(height: 16),
              Text(title, style: context.typography.sheetTitle),
              if (subtitle case final subtitle?) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: context.typography.cardSubtitle.copyWith(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
            ],
            ...children,
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: VanepSecondaryButton(
                    label: secondaryLabel,
                    onPressed: onSecondary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: VanepPrimaryButton(
                    label: primaryLabel,
                    leadingIcon: primaryIcon,
                    isLoading: isPrimaryLoading,
                    isDestructive: isPrimaryDestructive,
                    neutralWhenDisabled: isPrimaryDestructive,
                    onPressed: onPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class VanepSheetHeader extends StatelessWidget {
  const VanepSheetHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: context.typography.sheetTitle)),
        ?action,
        const CloseButton(),
      ],
    );
  }
}

class VanepSheetHandle extends StatelessWidget {
  const VanepSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: context.palette.textMuted,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
