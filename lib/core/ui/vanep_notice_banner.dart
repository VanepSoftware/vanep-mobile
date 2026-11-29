import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const double noticeIconSize = 22;

// The yellow notice of the design: an icon, a bold title and/or a message.
class VanepNoticeBanner extends StatelessWidget {
  const VanepNoticeBanner({
    this.title,
    this.message,
    this.icon = Icons.info_outline,
    super.key,
  }) : assert(title != null || message != null);

  final String? title;
  final String? message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final title = this.title;
    final message = this.message;
    final centered = title == null || message == null;
    return Material(
      color: palette.warningSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        side: BorderSide(color: palette.warningBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Icon(icon, size: noticeIconSize, color: palette.warningText),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: context.typography.sectionTitle.copyWith(
                        color: palette.warningInk,
                      ),
                    ),
                  if (title != null && message != null)
                    const SizedBox(height: 4),
                  if (message != null)
                    Text(
                      message,
                      style: context.typography.cardSubtitle.copyWith(
                        color: palette.warningInk,
                        height: 1.45,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
