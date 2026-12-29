import 'package:material_ui/material_ui.dart';

class VanepScrollBehavior extends MaterialScrollBehavior {
  const VanepScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
