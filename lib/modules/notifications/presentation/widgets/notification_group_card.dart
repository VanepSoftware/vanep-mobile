import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';

class NotificationGroupCard extends StatelessWidget {
  const NotificationGroupCard({
    required this.heading,
    required this.rows,
    super.key,
  });

  final Widget heading;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: heading,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: VanepDividedCard(children: rows),
        ),
      ],
    );
  }
}
