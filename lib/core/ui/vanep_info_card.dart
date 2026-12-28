import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';

class VanepInfoItem {
  const VanepInfoItem({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;
}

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
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            if (item.icon case final icon?) ...[
              Icon(
                icon,
                size: noticeIconSize,
                color: context.palette.textSecondary,
              ),
              const SizedBox(width: 14),
            ],
            Expanded(flex: 2, child: Text(item.label, style: style)),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: Text(
                item.value,
                textAlign: TextAlign.end,
                style: style.copyWith(
                  color: context.palette.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
