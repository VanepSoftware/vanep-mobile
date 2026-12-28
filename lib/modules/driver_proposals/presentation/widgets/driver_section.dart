import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';

// A titled block of the driver's negotiation pages, with the title on the same
// line as the shared blocks of the negotiation.
class DriverSection extends StatelessWidget {
  const DriverSection({
    required this.child,
    this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String? title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    if (title == null) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VanepSectionHeader(
          title: title,
          actionLabel: actionLabel,
          onAction: onAction,
        ),
        SizedBox(height: actionLabel == null ? 12 : 0),
        child,
      ],
    );
  }
}
