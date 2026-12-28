import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

// Yellow, and red in the last hours.
class VanepDeadlineCard extends StatelessWidget {
  const VanepDeadlineCard({
    required this.text,
    this.isUrgent = false,
    super.key,
  });

  final String text;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final colors = VanepNoticeColors.of(
      context.palette,
      isUrgent ? VanepNoticeTone.danger : VanepNoticeTone.attention,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.hourglass_top, size: noticeIconSize, color: colors.icon),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              style: context.typography.ratingLabel.copyWith(
                fontSize: 14,
                height: 1.4,
                color: colors.title,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
