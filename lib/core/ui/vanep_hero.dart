import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_deadline_card.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';

const heroDrawingWidth = 184.0;

const heroCardDrawingWidth = 160.0;

// The state of a page: the drawing, the title and what happens next. It sits
// straight on the page; VanepHeroCard is the same thing inside a card.
class VanepHero extends StatelessWidget {
  const VanepHero({
    required this.illustration,
    required this.title,
    this.text,
    super.key,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        VanepIllustration(
          asset: illustration,
          width: heroDrawingWidth,
          backdrop: VanepIllustrationBackdrop.page,
        ),
        const SizedBox(height: 22),
        VanepHeroTexts(title: title, text: text),
      ],
    );
  }
}

class VanepHeroCard extends StatelessWidget {
  const VanepHeroCard({
    required this.illustration,
    required this.title,
    this.text,
    this.deadline,
    super.key,
  });

  final VanepIllustrationAsset illustration;
  final String title;
  final String? text;
  final VanepDeadlineCard? deadline;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      child: Column(
        children: [
          VanepIllustration(asset: illustration, width: heroCardDrawingWidth),
          const SizedBox(height: 18),
          VanepHeroTexts(title: title, text: text, titleSize: 22),
          if (deadline case final deadline?) ...[
            const SizedBox(height: 16),
            deadline,
          ],
        ],
      ),
    );
  }
}

class VanepHeroTexts extends StatelessWidget {
  const VanepHeroTexts({
    required this.title,
    this.text,
    this.titleSize,
    super.key,
  });

  final String title;
  final String? text;
  final double? titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: context.typography.heroTitle.copyWith(fontSize: titleSize),
          ),
        ),
        if (text case final text?) ...[
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: context.typography.body.copyWith(
              height: 1.45,
              color: context.palette.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
