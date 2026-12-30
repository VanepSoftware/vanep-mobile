import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const double noticeIconSize = 22;

// attention is the yellow notice of the design; info is the blue one, for
// something that is still on its way and needs nothing from the person;
// danger is the red one, for what did not go through.
enum VanepNoticeTone { attention, info, danger }

class VanepNoticeColors {
  const VanepNoticeColors({
    required this.surface,
    required this.border,
    required this.icon,
    required this.title,
    required this.message,
  });

  factory VanepNoticeColors.of(VanepPalette palette, VanepNoticeTone tone) {
    return switch (tone) {
      VanepNoticeTone.attention => VanepNoticeColors(
        surface: palette.warningSurface,
        border: palette.warningBorder,
        icon: palette.warningText,
        title: palette.warningInk,
        message: palette.warningInk,
      ),
      VanepNoticeTone.info => VanepNoticeColors(
        surface: palette.infoSurface,
        border: palette.infoBorder,
        icon: palette.action,
        title: palette.infoInk,
        message: palette.infoText,
      ),
      VanepNoticeTone.danger => VanepNoticeColors(
        surface: palette.dangerSurface,
        border: palette.dangerBorder,
        icon: palette.danger,
        title: palette.dangerText,
        message: palette.dangerText,
      ),
    };
  }

  final Color surface;
  final Color border;
  final Color icon;
  final Color title;
  final Color message;
}

// A notice of the design: an icon (or a [leading] widget, like a spinner), a
// bold title and/or a message. With [onTap] the whole card leads somewhere
// and ends in a chevron; with [onAction] it ends in an outlined button.
class VanepNoticeBanner extends StatelessWidget {
  const VanepNoticeBanner({
    this.title,
    this.message,
    this.icon = Icons.info_outline,
    this.tone = VanepNoticeTone.attention,
    this.leading,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.onTap,
    this.onTapHint,
    super.key,
  }) : assert(title != null || message != null),
       assert((actionLabel == null) == (onAction == null));

  final String? title;
  final String? message;
  final IconData icon;
  final VanepNoticeTone tone;
  final Widget? leading;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final VoidCallback? onTap;
  final String? onTapHint;

  @override
  Widget build(BuildContext context) {
    final colors = VanepNoticeColors.of(context.palette, tone);
    final title = this.title;
    final message = this.message;
    final onTap = this.onTap;
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    final centered = onTap != null || title == null || message == null;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: centered
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          SizedBox.square(
            dimension: noticeIconSize,
            child:
                leading ?? Icon(icon, size: noticeIconSize, color: colors.icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  Text(
                    title,
                    style: context.typography.sectionTitle.copyWith(
                      color: colors.title,
                    ),
                  ),
                if (title != null && message != null)
                  SizedBox(height: onTap == null ? 4 : 2),
                if (message != null)
                  Text(
                    message,
                    style: context.typography.cardSubtitle.copyWith(
                      color: colors.message,
                      height: 1.45,
                    ),
                  ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 10),
                  VanepNoticeAction(
                    label: actionLabel,
                    icon: actionIcon,
                    color: colors.icon,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: noticeIconSize, color: colors.icon),
          ],
        ],
      ),
    );
    return Semantics(
      button: onTap != null,
      onTapHint: onTapHint,
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

class VanepNoticeAction extends StatelessWidget {
  const VanepNoticeAction({
    required this.label,
    required this.color,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final style = OutlinedButton.styleFrom(
      foregroundColor: color,
      side: BorderSide(color: color),
      visualDensity: VisualDensity.compact,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    final text = Text(label, style: context.typography.button);
    return icon == null
        ? OutlinedButton(onPressed: onPressed, style: style, child: text)
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: Icon(icon, size: 18),
            label: text,
          );
  }
}
