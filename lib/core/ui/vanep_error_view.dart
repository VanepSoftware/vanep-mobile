import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepErrorView extends StatelessWidget {
  const VanepErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
    this.detail,
    super.key,
  });

  final String message;
  final String? detail;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 48),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.typography.cardSubtitle,
          ),
          if (detail case final detail?) ...[
            const SizedBox(height: 4),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: context.typography.cardSubtitle,
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            onPressed: onRetry,
            child: Text(retryLabel, style: context.typography.ratingLabel),
          ),
        ],
      ),
    );
  }
}
