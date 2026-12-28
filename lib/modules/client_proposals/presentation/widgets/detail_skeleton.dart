import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';

const detailSkeletonLineHeight = 12.0;

// The driver card followed by one card per section, each with the height of
// its content.
class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({
    required this.sectionHeights,
    this.showsPrice = false,
    super.key,
  });

  final List<double> sectionHeights;
  final bool showsPrice;

  @override
  Widget build(BuildContext context) {
    return VanepSkeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          VanepCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Bone.circle(size: 40),
                    SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Bone(width: 148, height: 14),
                        SizedBox(height: 8),
                        Bone(width: 96, height: 10),
                      ],
                    ),
                  ],
                ),
                if (showsPrice) ...const [
                  SizedBox(height: 18),
                  Bone(width: 170, height: 34),
                  SizedBox(height: 18),
                  Bone(width: 130, height: detailSkeletonLineHeight),
                ],
              ],
            ),
          ),
          for (final height in sectionHeights) ...[
            const SizedBox(height: 16),
            VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Bone(width: 120, height: detailSkeletonLineHeight),
                  const SizedBox(height: 14),
                  Bone(width: double.infinity, height: height),
                  const SizedBox(height: 14),
                  const Bone(width: 180, height: detailSkeletonLineHeight),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
