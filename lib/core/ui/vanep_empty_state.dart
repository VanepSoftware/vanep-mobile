import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';

class VanepEmptyState extends StatelessWidget {
  const VanepEmptyState({
    required this.illustration,
    required this.title,
    this.text,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    super.key,
  }) : assert((actionLabel == null) == (onAction == null));

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VanepHero(illustration: illustration, title: title, text: text),
          if (actionLabel case final actionLabel?) ...[
            const SizedBox(height: 24),
            VanepPrimaryButton(
              label: actionLabel,
              leadingIcon: actionIcon,
              onPressed: onAction,
            ),
          ],
        ],
      ),
    );
  }
}
