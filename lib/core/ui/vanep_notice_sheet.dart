import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';

// True when the person takes the action; false when they dismiss the sheet.
Future<bool> showVanepNoticeSheet({
  required BuildContext context,
  required VanepIllustrationAsset illustration,
  required String title,
  required String actionLabel,
  String? text,
  IconData? actionIcon,
  String? dismissLabel,
}) async {
  final takesAction = await showVanepSheet<bool>(
    context: context,
    builder: (_) => VanepNoticeSheet(
      illustration: illustration,
      title: title,
      text: text,
      actionLabel: actionLabel,
      actionIcon: actionIcon,
      dismissLabel: dismissLabel,
    ),
  );
  return takesAction ?? false;
}

class VanepNoticeSheet extends StatelessWidget {
  const VanepNoticeSheet({
    required this.illustration,
    required this.title,
    required this.actionLabel,
    this.text,
    this.actionIcon,
    this.dismissLabel,
    super.key,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;
  final String actionLabel;
  final IconData? actionIcon;
  final String? dismissLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 26),
            VanepIllustration(asset: illustration, width: heroCardDrawingWidth),
            const SizedBox(height: 20),
            VanepHeroTexts(title: title, text: text, titleSize: 22),
            const SizedBox(height: 24),
            VanepPrimaryButton(
              label: actionLabel,
              leadingIcon: actionIcon,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            if (dismissLabel case final dismissLabel?) ...[
              const SizedBox(height: 4),
              VanepLinkButton(
                label: dismissLabel,
                color: context.palette.textSecondary,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
