import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';

const contractSkeletonSpacing = 16.0;

const contractSkeletonSectionHeights = [110.0, 150.0];

class ContractDetailSkeleton extends StatelessWidget {
  const ContractDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const VanepCard(
            child: Column(
              children: [
                SizedBox(height: 10),
                Bone(width: 110, height: 100, uniRadius: 12),
                SizedBox(height: 18),
                Bone(width: 190, height: 20, uniRadius: 6),
                SizedBox(height: 18),
                Bone(width: double.infinity, height: 46, uniRadius: 12),
                SizedBox(height: 8),
              ],
            ),
          ),
          for (final height in contractSkeletonSectionHeights) ...[
            const SizedBox(height: contractSkeletonSpacing),
            VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Bone(width: 120, height: 12, uniRadius: 6),
                  const SizedBox(height: 14),
                  Bone(width: double.infinity, height: height, uniRadius: 10),
                  const SizedBox(height: 14),
                  const Bone(width: 180, height: 12, uniRadius: 6),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
