import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notification_group_card.dart';
import 'package:vanep_mobile/modules/notifications/presentation/widgets/notification_row.dart';

const notificationsSkeletonGroups = [2, 1, 2];

class NotificationsSkeleton extends StatelessWidget {
  const NotificationsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeleton(
      child: ListView(
        children: [
          for (final rowCount in notificationsSkeletonGroups)
            NotificationGroupCard(
              heading: const Bone(width: 64, height: 12, uniRadius: 6),
              rows: [
                for (var row = 0; row < rowCount; row++)
                  const NotificationRowSkeleton(),
              ],
            ),
        ],
      ),
    );
  }
}

class NotificationRowSkeleton extends StatelessWidget {
  const NotificationRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: notificationRowPadding,
      child: Row(
        spacing: 12,
        children: [
          SizedBox(
            height: notificationIconSlotHeight,
            child: Center(
              child: Bone.square(size: notificationIconSize, uniRadius: 6),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Bone(width: 148, height: 13, uniRadius: 6),
              Bone(width: 104, height: 10, uniRadius: 5),
            ],
          ),
        ],
      ),
    );
  }
}
