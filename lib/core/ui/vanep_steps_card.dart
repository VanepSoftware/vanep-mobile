import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_brand_surface.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

enum VanepStepState { done, current, pending }

class VanepStep {
  const VanepStep({
    required this.title,
    required this.state,
    this.hint,
    this.onTap,
  });

  final String title;
  final VanepStepState state;

  /// Shown under the current step only.
  final String? hint;

  /// Null for a step there is nothing to open, like an account already made.
  final VoidCallback? onTap;
}

/// The navy "complete your registration" card of every profile: overline
/// with the count, title, progress bar, numbered steps linked by a track,
/// the current one with a halo, and one action.
class VanepStepsCard extends StatelessWidget {
  const VanepStepsCard({
    required this.overline,
    required this.title,
    required this.steps,
    required this.actionLabel,
    required this.onAction,
    this.actionIcon = Icons.arrow_forward,
    super.key,
  });

  final String overline;
  final String title;
  final List<VanepStep> steps;
  final String actionLabel;
  final IconData actionIcon;

  /// Null disables the action, for instance while it is running.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final done = steps.where((step) => step.state == VanepStepState.done);
    return DecoratedBox(
      decoration: vanepBrandSurfaceDecoration(palette: context.palette),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              overline.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.72,
                color: VanepColors.brandMeter,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: VanepColors.onBrand,
                height: 1.2,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: steps.isEmpty ? 0 : done.length / steps.length,
                minHeight: 6,
                backgroundColor: VanepColors.onBrandProgressTrack,
                valueColor: const AlwaysStoppedAnimation(
                  VanepColors.brandMeter,
                ),
              ),
            ),
            const SizedBox(height: 10),
            VanepStepTrack(steps: steps),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VanepColors.onBrand,
                  foregroundColor: VanepColors.brandNavy,
                  disabledBackgroundColor: VanepColors.onBrandDisabled,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onAction,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: VanepColors.brandNavy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(actionIcon, size: 18, color: VanepColors.brandNavy),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VanepStepStyle {
  const VanepStepStyle({
    required this.done,
    required this.doneCheck,
    required this.doneTitle,
    required this.doneTitleWeight,
    required this.current,
    required this.currentNumber,
    required this.currentHalo,
    required this.pending,
    required this.pendingNumber,
    required this.pendingLine,
    required this.title,
    required this.hint,
    required this.markerSize,
    required this.minHeight,
    this.markerFill,
  });

  VanepStepStyle.warning(VanepPalette palette)
    : this(
        done: palette.success,
        doneCheck: palette.card,
        doneTitle: palette.textSecondary,
        doneTitleWeight: FontWeight.w500,
        current: palette.warning,
        currentNumber: palette.warningText,
        currentHalo: palette.warning.withValues(alpha: 0.2),
        pending: palette.warning.withValues(alpha: 0.65),
        pendingNumber: palette.warningText,
        pendingLine: palette.warning.withValues(alpha: 0.4),
        title: palette.textPrimary,
        hint: palette.textSecondary,
        markerSize: 26,
        minHeight: 46,
        markerFill: palette.card,
      );

  static const VanepStepStyle brand = VanepStepStyle(
    done: VanepColors.brandMeter,
    doneCheck: VanepColors.brandNavyDeep,
    doneTitle: VanepColors.onBrandDone,
    doneTitleWeight: FontWeight.w600,
    current: VanepColors.brandMeter,
    currentNumber: VanepColors.brandMeter,
    currentHalo: VanepColors.brandMeterHalo,
    pending: VanepColors.onBrandOutline,
    pendingNumber: VanepColors.onBrandStepPending,
    pendingLine: VanepColors.onBrandBorderStrong,
    title: VanepColors.onBrand,
    hint: VanepColors.onBrandHint,
    markerSize: 28,
    minHeight: 52,
  );

  final Color done;
  final Color doneCheck;
  final Color doneTitle;
  final FontWeight doneTitleWeight;
  final Color current;
  final Color currentNumber;
  final Color currentHalo;
  final Color pending;
  final Color pendingNumber;
  final Color pendingLine;
  final Color title;
  final Color hint;
  final double markerSize;
  final double minHeight;
  final Color? markerFill;
}

class VanepStepTrack extends StatelessWidget {
  const VanepStepTrack({
    required this.steps,
    this.style = VanepStepStyle.brand,
    super.key,
  });

  final List<VanepStep> steps;
  final VanepStepStyle style;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, step) in steps.indexed)
          VanepStepRow(
            number: '${index + 1}',
            step: step,
            style: style,
            lineAbove: index == 0
                ? null
                : steps[index - 1].state == VanepStepState.done,
            lineBelow: index == steps.length - 1
                ? null
                : step.state == VanepStepState.done,
          ),
      ],
    );
  }
}

class VanepStepRow extends StatelessWidget {
  const VanepStepRow({
    required this.number,
    required this.step,
    required this.style,
    this.lineAbove,
    this.lineBelow,
    super.key,
  });

  final String number;
  final VanepStep step;
  final VanepStepStyle style;

  /// Track segments linking this step to its neighbours, like a timeline:
  /// null for none, true when the stretch is already walked (lit).
  final bool? lineAbove;
  final bool? lineBelow;

  Widget segment(bool? walked) => Expanded(
    child: walked == null
        ? const SizedBox.shrink()
        : Center(
            child: Container(
              width: 2,
              color: walked ? style.done : style.pendingLine,
            ),
          ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final done = step.state == VanepStepState.done;
    final current = step.state == VanepStepState.current;
    final hint = current ? step.hint : null;
    return Semantics(
      button: step.onTap != null,
      label: done
          ? l10n.vanepStepDone(step.title)
          : current
          ? l10n.vanepStepCurrent(step.title)
          : null,
      hint: hint,
      excludeSemantics: done || current,
      child: InkWell(
        onTap: step.onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: style.minHeight),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      segment(lineAbove),
                      VanepStepMarker(
                        number: number,
                        done: done,
                        current: current,
                        style: style,
                      ),
                      segment(lineBelow),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),
                      Text(
                        step.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: done
                              ? style.doneTitleWeight
                              : FontWeight.w700,
                          color: done ? style.doneTitle : style.title,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: style.hint,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class VanepStepMarker extends StatelessWidget {
  const VanepStepMarker({
    required this.number,
    required this.done,
    required this.current,
    required this.style,
    super.key,
  });

  final String number;
  final bool done;
  final bool current;
  final VanepStepStyle style;

  @override
  Widget build(BuildContext context) => Container(
    width: style.markerSize,
    height: style.markerSize,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? style.done : style.markerFill,
      border: done
          ? null
          : Border.all(
              color: current ? style.current : style.pending,
              width: 2,
            ),
      // The current step is marked by a halo, like VanepCurrentDot, not by
      // a word.
      boxShadow: current
          ? [BoxShadow(color: style.currentHalo, spreadRadius: 4)]
          : null,
    ),
    child: done
        ? Icon(Icons.check, size: 17, color: style.doneCheck)
        : Text(
            number,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: current ? style.currentNumber : style.pendingNumber,
            ),
          ),
  );
}
