import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepSecondaryButton extends StatelessWidget {
  const VanepSecondaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.leading,
    this.onBrand = false,
    this.isDestructive = false,
    this.compact = false,
    super.key,
  }) : assert(icon == null || leading == null);

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  // For marks that are not an icon font glyph, such as a brand logo.
  final Widget? leading;

  final bool onBrand;

  final bool isDestructive;

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: compact ? 40 : 52,
        minWidth: compact ? 0 : double.infinity,
      ),
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          tapTargetSize: compact ? MaterialTapTargetSize.shrinkWrap : null,
          foregroundColor: onBrand
              ? VanepColors.onBrand
              : (isDestructive
                    ? context.palette.dangerText
                    : context.palette.textPrimary),
          disabledForegroundColor: context.palette.textMuted,
          side: onBrand
              ? BorderSide.none
              : BorderSide(
                  color: isDestructive
                      ? context.palette.dangerBorder
                      : context.palette.inputBorder,
                ),
          backgroundColor: onBrand
              ? VanepColors.onBrand.withValues(alpha: 0.14)
              : (isDestructive
                    ? context.palette.dangerSurface
                    : context.palette.card),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 16),
        ),
        child: isLoading
            ? SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: context.palette.action,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  if (icon != null || leading != null) ...[
                    leading ?? Icon(icon, size: compact ? 18 : 20),
                    SizedBox(width: compact ? 6 : 10),
                  ],
                  // A label never breaks mid-word: side by side buttons are
                  // narrow, so it shrinks to fit on one line instead.
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: context.typography.button,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
