import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepPrimaryButton extends StatelessWidget {
  const VanepPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.onBrand = false,
    this.leadingIcon,
    this.trailingIcon,
    this.leading,
    this.neutralWhenDisabled = false,
    this.isDestructive = false,
    this.isLocked = false,
    this.compact = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool onBrand;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  // A widget before the label, like a spinner of a disabled button.
  final Widget? leading;
  // Disabled in the neutral gray of the design, for something the person
  // cannot do yet, instead of the faded action color.
  final bool neutralWhenDisabled;
  // The red button of an action that cannot be undone.
  final bool isDestructive;
  // Gray with a lock, but it still answers taps to explain why.
  final bool isLocked;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final leadingIcon = isLocked ? Icons.lock_outline : this.leadingIcon;
    final background = onBrand
        ? VanepColors.onBrand
        : isDestructive
        ? context.palette.danger
        : isLocked
        ? context.palette.disabledSurface
        : context.palette.action;
    final foreground = onBrand
        ? VanepColors.brandNavy
        : isLocked
        ? context.palette.disabledText
        : context.palette.onAction;

    return SizedBox(
      height: compact ? 44 : 52,
      width: compact ? null : double.infinity,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledBackgroundColor: neutralWhenDisabled
              ? context.palette.disabledSurface
              : background.withValues(alpha: isLoading ? 0.75 : 0.45),
          disabledForegroundColor: neutralWhenDisabled
              ? context.palette.disabledText
              : foreground,
          elevation: 0,
          padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: isLoading
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: foreground,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  if (leading case final leading?) ...[
                    SizedBox.square(dimension: 18, child: leading),
                    const SizedBox(width: 10),
                  ],
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: context.typography.button,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    SizedBox(width: compact ? 6 : 8),
                    Icon(trailingIcon, size: compact ? 18 : 20),
                  ],
                ],
              ),
      ),
    );
  }
}
