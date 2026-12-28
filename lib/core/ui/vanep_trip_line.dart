import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';

const tripLineHeight = 38.0;

const tripLineIconSize = 20.0;

const tripLineVanWidth = 66.0;

const tripLineStroke = 3.0;

const tripLineStopSize = 11.0;

const tripLabelMargin = 0.01;

const tripLineAxis = tripLineHeight - 6;

typedef TripLineLabel = ({double at, String text});

// The room is how much of the line the label at its end may take.
typedef TripLineMarks = ({
  List<double> stops,
  List<TripLineLabel> labels,
  double edgeRoom,
});

class TripLineTone {
  const TripLineTone({
    required this.background,
    required this.track,
    required this.start,
    required this.end,
    required this.label,
    required this.van,
  });

  TripLineTone.plain(VanepPalette palette, {Color? label})
    : this(
        background: palette.card,
        track: palette.actionBorder,
        start: palette.action,
        end: palette.textMuted,
        label: label ?? palette.textSecondary,
        van: VanepIllustrationAsset.vanBlue,
      );

  final Color background;
  final Color track;
  final Color start;
  final Color end;
  final Color label;
  final VanepIllustrationAsset van;

  static const onBrand = TripLineTone(
    background: VanepColors.brandNavy,
    track: VanepColors.brandTrack,
    start: VanepColors.brandMeter,
    end: VanepColors.brandTrackEnd,
    label: VanepColors.onBrandLabel,
    van: VanepIllustrationAsset.vanWhite,
  );
}

IconData tripDestinationIcon(RouteLeg leg) {
  return switch (leg) {
    RouteLeg.outbound => Icons.school_rounded,
    RouteLeg.homebound => Icons.home_rounded,
  };
}

IconData tripOriginIcon(RouteLeg leg) {
  return switch (leg) {
    RouteLeg.outbound => Icons.home_rounded,
    RouteLeg.homebound => Icons.school_rounded,
  };
}

// The way of a trip, with the van waiting at its start.
class VanepTripLine extends StatelessWidget {
  const VanepTripLine({
    required this.leg,
    required this.marks,
    required this.tone,
    super.key,
  });

  final RouteLeg leg;
  final TripLineMarks marks;
  final TripLineTone tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: tripLineHeight,
          child: CustomPaint(
            painter: TripTrackPainter(stops: marks.stops, tone: tone),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: tripLineAxis - tripLineIconSize / 2,
                  child: Icon(
                    tripOriginIcon(leg),
                    size: tripLineIconSize,
                    color: tone.start,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: tripLineAxis - tripLineIconSize / 2,
                  child: Icon(
                    tripDestinationIcon(leg),
                    size: tripLineIconSize,
                    color: tone.end,
                  ),
                ),
                Positioned(
                  left: tripLineIconSize,
                  bottom: 2,
                  child: VanepIllustration(
                    asset: tone.van,
                    width: tripLineVanWidth,
                    backdrop: tone == TripLineTone.onBrand
                        ? VanepIllustrationBackdrop.brand
                        : VanepIllustrationBackdrop.card,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        TripLineLabels(
          labels: marks.labels,
          edgeRoom: marks.edgeRoom,
          color: tone.label,
        ),
      ],
    );
  }
}

class TripTrackPainter extends CustomPainter {
  const TripTrackPainter({required this.stops, required this.tone});

  final List<double> stops;
  final TripLineTone tone;

  @override
  void paint(Canvas canvas, Size size) {
    const start = tripLineIconSize - 4;
    final end = size.width - start;
    canvas.drawLine(
      const Offset(start, tripLineAxis),
      Offset(end, tripLineAxis),
      Paint()
        ..color = tone.track
        ..strokeWidth = tripLineStroke,
    );
    for (final stop in stops) {
      final center = Offset(start + (end - start) * stop, tripLineAxis);
      canvas
        ..drawCircle(
          center,
          tripLineStopSize / 2,
          Paint()..color = tone.background,
        )
        ..drawCircle(
          center,
          (tripLineStopSize - tripLineStroke) / 2,
          Paint()
            ..color = tone.end
            ..style = PaintingStyle.stroke
            ..strokeWidth = tripLineStroke,
        );
    }
  }

  @override
  bool shouldRepaint(TripTrackPainter oldDelegate) =>
      oldDelegate.stops != stops || oldDelegate.tone != tone;
}

// Each label sits under its stop and only takes the room up to the next one.
class TripLineLabels extends StatelessWidget {
  const TripLineLabels({
    required this.labels,
    required this.edgeRoom,
    required this.color,
    super.key,
  });

  final List<TripLineLabel> labels;
  final double edgeRoom;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final style = context.typography.ratingLabel.copyWith(
      fontWeight: FontWeight.w600,
      color: color,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return Stack(
          children: [
            // Gives the row its height, since a positioned label does not.
            Text('', style: style),
            for (final (index, label) in labels.indexed)
              if (tripLabelSpan(
                    [for (final other in labels) other.at],
                    index,
                    edgeRoom: edgeRoom,
                  )
                  case final span)
                Positioned(
                  left: span.start * width,
                  width: (span.end - span.start) * width,
                  child: Text(
                    label.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: switch (label.at) {
                      0 => TextAlign.left,
                      1 => TextAlign.right,
                      _ => TextAlign.center,
                    },
                    style: style,
                  ),
                ),
          ],
        );
      },
    );
  }
}

({double start, double end}) tripLabelSpan(
  List<double> positions,
  int index, {
  required double edgeRoom,
}) {
  bool isEdge(double at) => at == 0 || at == 1;

  // A centered label needs room on both sides, an edge one on a single side.
  double boundaryBetween(double left, double right) {
    final leftWeight = isEdge(left) ? 2 : 1;
    final rightWeight = isEdge(right) ? 2 : 1;
    return left + (right - left) * leftWeight / (leftWeight + rightWeight);
  }

  final at = positions[index];
  final start = index == 0
      ? 0.0
      : boundaryBetween(positions[index - 1], at) + tripLabelMargin;
  final end = index == positions.length - 1
      ? 1.0
      : boundaryBetween(at, positions[index + 1]) - tripLabelMargin;
  if (at == 0) return (start: start, end: math.min(end, edgeRoom));
  if (at == 1) return (start: math.max(start, 1 - edgeRoom), end: end);
  final reach = at - start < end - at ? at - start : end - at;
  return (start: at - reach, end: at + reach);
}
