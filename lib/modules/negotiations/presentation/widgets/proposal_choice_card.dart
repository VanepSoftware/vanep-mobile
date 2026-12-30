import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';

// One choice among a few, as a card with a line for each.
class ProposalChoiceCard<T> extends StatelessWidget {
  const ProposalChoiceCard({
    required this.options,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<T> options;
  final String Function(T option) labelOf;
  final T? selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Column(
        children: [
          for (final (index, option) in options.indexed) ...[
            if (index > 0) Divider(height: 1, color: context.palette.divider),
            ProposalChoiceOption(
              label: labelOf(option),
              isSelected: option == selected,
              onTap: () => onSelected(option),
            ),
          ],
        ],
      ),
    );
  }
}
