import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepNoticeBanner extends StatelessWidget {
  const VanepNoticeBanner({
    required this.message,
    this.title,
    this.icon = Icons.info_outline,
    super.key,
  });

  final String message;
  final String? title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Container(
      decoration: BoxDecoration(
        color: context.palette.warningSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.palette.warning, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(title, style: context.typography.sectionTitle),
                  const SizedBox(height: 4),
                ],
                Text(
                  message,
                  style: context.typography.cardSubtitle.copyWith(
                    color: context.palette.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
