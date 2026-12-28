import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

const vanepDeckCardHeight = 234.0;

const vanepDeckCardRadius = 24.0;

const vanepDeckMaxTextScale = 1.3;

const deckLayerRadius = 22.0;

const deckLayerStep = 14.0;

const deckLayerInset = 12.0;

const deckExitGap = 24.0;

const deckFlingVelocity = 300.0;

const deckTurnDuration = Duration(milliseconds: 280);

// Text grows by a different factor at each size, so the one of the small text of
// a card tells how much taller the card has to be. It never gets shorter.
double deckHeightFactorOf(BuildContext context) {
  const fontSize = 14.0;
  final textScale = MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;
  return math.max(1, textScale);
}

// How far a card is from a place on the ring, by the shorter way around.
double deckRingDistance(int index, double position, int count) {
  final ahead = (index - position) % count;
  return math.min(ahead, count - ahead);
}

// Cards of the same size on a ring, one at a time: the front one leaves to the
// left and the next one rises from the layers that peek out behind it. After the
// last card comes the first one again.
class VanepCardDeck extends StatefulWidget {
  const VanepCardDeck({required this.cards, super.key})
    : assert(cards.length > 0, 'A deck needs a card');

  final List<Widget> cards;

  @override
  State<VanepCardDeck> createState() => VanepCardDeckState();
}

class VanepCardDeckState extends State<VanepCardDeck>
    with SingleTickerProviderStateMixin {
  // Every turn moves it by one, so it keeps growing around the ring.
  late final AnimationController position = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  int get count => widget.cards.length;

  int get frontTurn => position.value.round();

  @override
  void didUpdateWidget(VanepCardDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCount = oldWidget.cards.length;
    if (oldCount == count) return;
    position.value = math.min(frontTurn % oldCount, count - 1).toDouble();
  }

  @override
  void dispose() {
    position.dispose();
    super.dispose();
  }

  void dragBy(double distance, double cardWidth) {
    position.value -= distance / cardWidth;
  }

  void settle(double velocity) {
    final value = position.value;
    turnTo(switch (velocity) {
      < -deckFlingVelocity => value.ceil(),
      > deckFlingVelocity => value.floor(),
      _ => value.round(),
    });
  }

  void turnTo(int turn) {
    final target = turn.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      position.value = target;
      return;
    }
    position.animateTo(
      target,
      duration: deckTurnDuration,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: vanepDeckMaxTextScale,
      child: Builder(
        builder: (context) => Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) => buildCards(
                context,
                Size(
                  constraints.maxWidth - deckLayerStep * 2,
                  vanepDeckCardHeight * deckHeightFactorOf(context),
                ),
              ),
            ),
            if (count > 1) ...[
              const SizedBox(height: 14),
              AnimatedBuilder(
                animation: position,
                builder: (context, _) => VanepDeckIndicator(
                  count: count,
                  position: position.value,
                  onTurn: (step) => turnTo(frontTurn + step),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildCards(BuildContext context, Size cardSize) {
    if (count == 1) {
      return SizedBox(
        height: cardSize.height,
        width: double.infinity,
        child: widget.cards.single,
      );
    }
    return GestureDetector(
      onHorizontalDragStart: (_) => position.stop(),
      onHorizontalDragUpdate: (details) =>
          dragBy(details.delta.dx, cardSize.width),
      onHorizontalDragEnd: (details) =>
          settle(details.velocity.pixelsPerSecond.dx),
      onHorizontalDragCancel: () => settle(0),
      child: SizedBox(
        height: cardSize.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: position,
          builder: (context, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              VanepDeckLayer(
                depth: 2,
                cardSize: cardSize,
                color: context.palette.deckFar,
              ),
              VanepDeckLayer(
                depth: 1,
                cardSize: cardSize,
                color: context.palette.deckNear,
              ),
              for (final turn in {
                position.value.ceil(),
                position.value.floor(),
              })
                VanepDeckCard(
                  key: ValueKey(turn % count),
                  size: cardSize,
                  distance: turn - position.value,
                  isFront: turn == frontTurn,
                  child: widget.cards[turn % count],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class VanepDeckLayer extends StatelessWidget {
  const VanepDeckLayer({
    required this.depth,
    required this.cardSize,
    required this.color,
    super.key,
  });

  final int depth;
  final Size cardSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: deckLayerInset * depth,
      bottom: deckLayerInset * depth,
      left: deckLayerStep * depth,
      width: cardSize.width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(deckLayerRadius),
        ),
      ),
    );
  }
}

class VanepDeckCard extends StatelessWidget {
  const VanepDeckCard({
    required this.size,
    required this.distance,
    required this.isFront,
    required this.child,
    super.key,
  });

  final Size size;

  // From the front of the deck: negative while it leaves to the left, positive
  // while it is still behind.
  final double distance;
  final bool isFront;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final behind = distance.clamp(0.0, 1.0);
    final leaving = distance.clamp(-1.0, 0.0);
    return Positioned(
      top: 0,
      left: leaving * (size.width + deckExitGap) + behind * deckLayerStep,
      width: size.width,
      height: size.height,
      child: Transform.scale(
        alignment: Alignment.centerRight,
        scale: lerpDouble(
          1,
          (size.height - deckLayerInset * 2) / size.height,
          behind,
        ),
        child: IgnorePointer(
          ignoring: !isFront,
          child: ExcludeSemantics(
            excluding: !isFront,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                color: context.palette.deckNear.withValues(alpha: behind),
                borderRadius: BorderRadius.circular(vanepDeckCardRadius),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class VanepDeckIndicator extends StatelessWidget {
  const VanepDeckIndicator({
    required this.count,
    required this.position,
    required this.onTurn,
    super.key,
  });

  final int count;
  final double position;
  final ValueChanged<int> onTurn;

  static const dotSize = 8.0;

  static const activeDotWidth = 22.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final front = position.round();
    String labelOf(int turn) => l10n.cardDeckPosition(turn % count + 1, count);

    return Semantics(
      container: true,
      value: labelOf(front),
      increasedValue: labelOf(front + 1),
      decreasedValue: labelOf(front - 1),
      onIncrease: () => onTurn(1),
      onDecrease: () => onTurn(-1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < count; index++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: buildDot(
                context,
                (1 - deckRingDistance(index, position, count)).clamp(0.0, 1.0),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildDot(BuildContext context, double activity) {
    return Container(
      width: lerpDouble(dotSize, activeDotWidth, activity),
      height: dotSize,
      decoration: BoxDecoration(
        color: Color.lerp(
          context.palette.deckDot,
          context.palette.action,
          activity,
        ),
        borderRadius: BorderRadius.circular(dotSize / 2),
      ),
    );
  }
}
