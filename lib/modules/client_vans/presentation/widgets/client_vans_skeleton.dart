import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';

class ClientVansSkeleton extends StatelessWidget {
  const ClientVansSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeleton(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const VanepCard(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Bone.square(
                  size: 44,
                  borderRadius: BorderRadius.all(Radius.circular(11)),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Bone.text(words: 2),
                      SizedBox(height: 6),
                      Bone.text(words: 1, fontSize: 12),
                    ],
                  ),
                ),
                Bone.circle(size: 40),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Bone(
            height: vanepDeckCardHeight,
            borderRadius: BorderRadius.circular(vanepDeckCardRadius),
          ),
          const SizedBox(height: 38),
          Row(
            children: [
              for (var index = 0; index < 3; index++) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: Bone(
                    height: 86,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Bone(height: 66, borderRadius: BorderRadius.circular(16)),
        ],
      ),
    );
  }
}
