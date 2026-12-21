import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';

const timelineDotRailWidth = 14.0;

const timelineIconMarkerSize = 28.0;

const timelineIconSize = 16.0;

const timelineConnectorWidth = 2.0;

enum VanepTimelineState { done, current, upcoming, failed }

enum VanepTimelineMarker { dot, icon }

class VanepTimelineEntry {
  const VanepTimelineEntry({
    required this.label,
    this.detail,
    this.state = VanepTimelineState.upcoming,
    this.trailing,
    this.isEmphasized = false,
    this.semanticLabel,
  });

  final String label;
  final String? detail;
  final VanepTimelineState state;
  final Widget? trailing;
  final bool isEmphasized;

  // Read before the label, since the marker of the state is only drawn.
  final String? semanticLabel;
}

class VanepTimeline extends StatelessWidget {
  const VanepTimeline({
    required this.entries,
    this.marker = VanepTimelineMarker.dot,
    this.currentSemanticLabel,
    super.key,
  });

  final List<VanepTimelineEntry> entries;
  final VanepTimelineMarker marker;
  final String? currentSemanticLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, entry) in entries.indexed)
          VanepTimelineRow(
            entry: entry,
            marker: marker,
            showsConnector: index < entries.length - 1,
            currentSemanticLabel: currentSemanticLabel,
          ),
      ],
    );
  }
}

class VanepTimelineRow extends StatelessWidget {
  const VanepTimelineRow({
    required this.entry,
    required this.marker,
    required this.showsConnector,
    this.currentSemanticLabel,
    super.key,
  });

  final VanepTimelineEntry entry;
  final VanepTimelineMarker marker;
  final bool showsConnector;
  final String? currentSemanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDot = marker == VanepTimelineMarker.dot;
    final isBold =
        entry.isEmphasized ||
        (isDot && entry.state == VanepTimelineState.current);
    final isQuiet = isDot
        ? entry.state == VanepTimelineState.done
        : !entry.isEmphasized;
    final detail = entry.detail;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: isDot ? timelineDotRailWidth : timelineIconMarkerSize,
            child: Column(
              children: [
                if (isDot) ...[
                  const SizedBox(height: 5),
                  VanepTimelineDot(
                    state: entry.state,
                    semanticLabel: currentSemanticLabel,
                  ),
                ] else
                  VanepTimelineIcon(state: entry.state),
                if (showsConnector)
                  Expanded(
                    child: Container(
                      key: const ValueKey('vanep-timeline-connector'),
                      width: timelineConnectorWidth,
                      margin: EdgeInsets.only(top: 4, bottom: isDot ? 0 : 4),
                      color: palette.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: isDot ? 0 : 4,
                bottom: showsConnector ? 16 : 0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.label,
                    semanticsLabel: switch (entry.semanticLabel) {
                      final state? => '$state, ${entry.label}',
                      null => null,
                    },
                    style: context.typography.cardSubtitle.copyWith(
                      fontSize: 14,
                      color: isQuiet
                          ? palette.textSecondary
                          : palette.textPrimary,
                      fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 12,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (entry.trailing case final trailing?) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }
}

class VanepTimelineDot extends StatelessWidget {
  const VanepTimelineDot({required this.state, this.semanticLabel, super.key});

  final VanepTimelineState state;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return switch (state) {
      VanepTimelineState.done || VanepTimelineState.failed => ExcludeSemantics(
        child: Container(
          width: currentDotSize,
          height: currentDotSize,
          decoration: BoxDecoration(
            color: state == VanepTimelineState.done
                ? palette.success
                : palette.danger,
            shape: BoxShape.circle,
          ),
        ),
      ),
      VanepTimelineState.current => VanepCurrentDot(
        isCurrent: true,
        semanticLabel: semanticLabel,
      ),
      VanepTimelineState.upcoming => const VanepCurrentDot(isCurrent: false),
    };
  }
}

class VanepTimelineIcon extends StatelessWidget {
  const VanepTimelineIcon({required this.state, super.key});

  final VanepTimelineState state;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (icon, surface, ink) = switch (state) {
      VanepTimelineState.done => (
        Icons.check,
        palette.successSurface,
        palette.success,
      ),
      VanepTimelineState.current => (
        Icons.hourglass_top,
        palette.warningSurface,
        palette.warningText,
      ),
      VanepTimelineState.upcoming => (
        Icons.remove,
        palette.avatarGraySurface,
        palette.avatarGrayText,
      ),
      VanepTimelineState.failed => (
        Icons.close,
        palette.dangerSurface,
        palette.danger,
      ),
    };
    return ExcludeSemantics(
      child: Container(
        width: timelineIconMarkerSize,
        height: timelineIconMarkerSize,
        decoration: BoxDecoration(color: surface, shape: BoxShape.circle),
        child: Icon(icon, size: timelineIconSize, color: ink),
      ),
    );
  }
}
