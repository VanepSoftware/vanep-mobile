import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

class VanepInfoItem {
  const VanepInfoItem({
    required this.label,
    required this.value,
    this.icon,
    this.detail,
    this.valueColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData? icon;

  // A second line under the value, such as what it was before.
  final String? detail;
  final Color? valueColor;

  // Opens where the value is changed.
  final VoidCallback? onTap;
}

// The label takes only the room it needs, up to this share of the line, so
// that large text does not break it in the middle of a word.
const infoLabelMaxShare = 0.55;

// What was agreed, one fact per line: the label at the left, the value at the
// right.
class VanepInfoCard extends StatelessWidget {
  const VanepInfoCard({required this.items, super.key});

  final List<VanepInfoItem> items;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Column(
        children: [
          for (final (index, item) in items.indexed) ...[
            if (index > 0)
              Divider(height: 1, thickness: 1, color: context.palette.divider),
            VanepInfoLine(item: item),
          ],
        ],
      ),
    );
  }
}

class VanepInfoLine extends StatelessWidget {
  const VanepInfoLine({required this.item, super.key});

  final VanepInfoItem item;

  @override
  Widget build(BuildContext context) {
    final style = context.typography.cardSubtitle.copyWith(
      fontSize: 14,
      height: 1.4,
    );
    final line = MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              if (item.icon case final icon?) ...[
                Icon(
                  icon,
                  size: noticeIconSize,
                  color: context.palette.textSecondary,
                ),
                const SizedBox(width: 14),
              ],
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * infoLabelMaxShare,
                ),
                child: Text(item.label, style: style),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.value,
                      textAlign: TextAlign.end,
                      style: style.copyWith(
                        color: item.valueColor ?? context.palette.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (item.detail case final detail?)
                      Text(
                        detail,
                        textAlign: TextAlign.end,
                        style: context.typography.cardSubtitle,
                      ),
                  ],
                ),
              ),
              if (item.onTap != null) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: context.palette.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
    final onTap = item.onTap;
    if (onTap == null) return line;
    return Semantics(
      button: true,
      child: InkWell(onTap: onTap, child: line),
    );
  }
}
