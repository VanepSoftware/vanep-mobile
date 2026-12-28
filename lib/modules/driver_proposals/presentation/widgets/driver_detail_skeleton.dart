import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';

class DriverDetailSkeleton extends StatelessWidget {
  const DriverDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          for (final height in const [40.0, 96.0, 160.0]) ...[
            VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Bone(width: 140, height: 12, uniRadius: 6),
                  const SizedBox(height: 14),
                  Bone(width: double.infinity, height: height, uniRadius: 10),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
