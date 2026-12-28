import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

// Why something ended: the reason, a line about it and, for a contract, that
// it is no longer valid.
class VanepClosedCard extends StatelessWidget {
  const VanepClosedCard({
    required this.icon,
    required this.title,
    this.text,
    this.note,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? text;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return VanepCard(
      color: palette.dangerSurface,
      borderColor: palette.dangerBorder,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: noticeIconSize, color: palette.danger),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.typography.cardTitle.copyWith(height: 1.4),
                ),
                if (text case final text?) ...[
                  const SizedBox(height: 4),
                  Text(
                    text,
                    style: context.typography.cardSubtitle.copyWith(
                      fontSize: 14,
                      height: 1.5,
                    ),
                  ),
                ],
                if (note case final note?) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        Icons.gpp_bad_outlined,
                        size: 18,
                        color: palette.danger,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          note,
                          style: context.typography.ratingLabel.copyWith(
                            fontWeight: FontWeight.w600,
                            color: palette.dangerText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
