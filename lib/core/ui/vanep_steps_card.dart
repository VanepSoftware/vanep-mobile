import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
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
      decoration: vanepBrandSurfaceDecoration(),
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
                backgroundColor: const Color(0x29FFFFFF),
                valueColor: const AlwaysStoppedAnimation(
                  VanepColors.brandMeter,
                ),
              ),
            ),
            const SizedBox(height: 10),
            for (final (index, step) in steps.indexed)
              VanepStepRow(
                number: '${index + 1}',
                step: step,
                lineAbove: index == 0
                    ? null
                    : steps[index - 1].state == VanepStepState.done,
                lineBelow: index == steps.length - 1
                    ? null
                    : step.state == VanepStepState.done,
              ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VanepColors.onBrand,
                  foregroundColor: VanepColors.brandNavy,
                  disabledBackgroundColor: const Color(0xB3FFFFFF),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: onAction,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          actionLabel,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: VanepColors.brandNavy,
                          ),
                        ),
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

class VanepStepRow extends StatelessWidget {
  const VanepStepRow({
    required this.number,
    required this.step,
    this.lineAbove,
    this.lineBelow,
    super.key,
  });

  final String number;
  final VanepStep step;

  /// Track segments linking this step to its neighbours, like a timeline:
  /// null for none, true when the stretch is already walked (lit).
  final bool? lineAbove;
  final bool? lineBelow;

  static Widget segment(bool? walked) => Expanded(
    child: walked == null
        ? const SizedBox.shrink()
        : Center(
            child: Container(
              width: 2,
              color: walked ? VanepColors.brandMeter : const Color(0x33FFFFFF),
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
          constraints: const BoxConstraints(minHeight: 52),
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
                          fontWeight: done ? FontWeight.w600 : FontWeight.w700,
                          color: done
                              ? const Color(0xBFFFFFFF)
                              : VanepColors.onBrand,
                        ),
                      ),
                      if (hint != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          hint,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xB8FFFFFF),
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
    super.key,
  });

  final String number;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? VanepColors.brandMeter : null,
      border: done
          ? null
          : Border.all(
              color: current ? VanepColors.brandMeter : const Color(0x59FFFFFF),
              width: 2,
            ),
      // The current step is marked by a halo, like VanepCurrentDot, not by
      // a word.
      boxShadow: current
          ? [
              BoxShadow(
                color: VanepColors.brandMeter.withValues(alpha: 0.28),
                spreadRadius: 4,
              ),
            ]
          : null,
    ),
    child: done
        ? const Icon(Icons.check, size: 17, color: VanepColors.brandNavyDeep)
        : MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Text(
              number,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: current
                    ? VanepColors.brandMeter
                    : const Color(0xCCFFFFFF),
              ),
            ),
          ),
  );
}
