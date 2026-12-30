import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepSection extends StatelessWidget {
  const VanepSection({
    required this.child,
    this.title,
    this.note,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.muted = false,
    super.key,
  });

  final Widget child;
  final String? title;
  final String? note;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    if (title == null) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: VanepSectionHeader(
            title: title,
            note: note,
            actionLabel: actionLabel,
            onAction: onAction,
            trailing: trailing,
            muted: muted,
          ),
        ),
        child,
      ],
    );
  }
}

class VanepSectionHeader extends StatelessWidget {
  const VanepSectionHeader({
    required this.title,
    this.note,
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.muted = false,
    super.key,
  });

  final String title;
  final String? note;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    final trailing = this.trailing;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            title,
            style: muted
                ? context.typography.ratingLabel.copyWith(
                    color: context.palette.textSecondary,
                  )
                : context.typography.sectionTitle,
          ),
        ),
        if (note != null)
          Text(
            note,
            style: context.typography.cardSubtitle.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(44, 44),
            ),
            child: Text(
              actionLabel,
              style: context.typography.linkAction.copyWith(fontSize: 14),
            ),
          ),
        if (trailing != null)
          Expanded(
            flex: 2,
            child: Align(alignment: Alignment.centerRight, child: trailing),
          ),
      ],
    );
  }
}
