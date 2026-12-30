import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_count_badge.dart';

class VanepTab<T> {
  const VanepTab({
    required this.value,
    required this.label,
    this.count,
    this.highlightsCount = false,
  });

  final T value;
  final String label;
  final int? count;
  final bool highlightsCount;
}

class VanepTabs<T> extends StatelessWidget {
  const VanepTabs({
    required this.tabs,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<VanepTab<T>> tabs;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.card,
      shape: Border(bottom: BorderSide(color: context.palette.cardBorder)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            for (final tab in tabs)
              Expanded(
                child: VanepTabButton(
                  label: tab.label,
                  count: tab.count,
                  highlightsCount: tab.highlightsCount,
                  isSelected: tab.value == selected,
                  onTap: () => onSelected(tab.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class VanepTabButton extends StatelessWidget {
  const VanepTabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count,
    this.highlightsCount = false,
    super.key,
  });

  final String label;
  final int? count;
  final bool highlightsCount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final style = context.typography.fieldLabel.copyWith(
      color: isSelected
          ? context.palette.textPrimary
          : context.palette.textSecondary,
    );
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                width: 3,
                color: isSelected ? context.palette.action : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                if (highlightsCount)
                  VanepCountBadge(count: count)
                else
                  Text('$count', style: style.copyWith(fontSize: 13)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
