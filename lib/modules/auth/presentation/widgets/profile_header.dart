import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    required this.name,
    required this.email,
    this.photoUrl,
    this.rating,
    this.city,
    this.statusLabel,
    this.statusColor,
    this.isSummaryLoading = false,
    this.hasSummaryLine = true,
    super.key,
  });

  final String name;
  final String? email;
  final String? photoUrl;
  final double? rating;
  final String? city;
  final String? statusLabel;
  final Color? statusColor;

  /// True while the profile summary request is in flight; the fields it feeds
  /// (photo, rating, city, status) render as skeletons until it settles.
  final bool isSummaryLoading;

  /// False for a client, who has no rating, city or status under the e-mail.
  final bool hasSummaryLine;

  @override
  Widget build(BuildContext context) {
    final hasRatingOrCity =
        rating != null || (city != null && city!.isNotEmpty);
    final hasStatus = statusLabel != null && statusLabel!.isNotEmpty;
    final showMetaSkeleton =
        hasSummaryLine && isSummaryLoading && !hasRatingOrCity && !hasStatus;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (isSummaryLoading && (photoUrl == null || photoUrl!.isEmpty))
          const VanepSkeleton(child: Bone.circle(size: 72))
        else
          VanepAvatar(photoUrl: photoUrl, size: 72),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: context.typography.pageTitle.copyWith(fontSize: 22),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (email != null && email!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  email!,
                  style: context.typography.cardSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (showMetaSkeleton) ...[
                const SizedBox(height: 8),
                const VanepSkeleton(child: Bone.text(width: 140, fontSize: 13)),
              ] else if (hasRatingOrCity) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (rating != null) ...[
                      const Icon(
                        Icons.star,
                        size: 15,
                        color: VanepColors.ratingStar,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        rating!.toStringAsFixed(1),
                        style: context.typography.ratingLabel,
                      ),
                    ],
                    if (rating != null && city != null)
                      Text(
                        ' · ',
                        style: TextStyle(color: context.palette.textMuted),
                      ),
                    if (city != null)
                      Flexible(
                        child: Text(
                          city!,
                          style: context.typography.cardSubtitle,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ] else if (hasStatus) ...[
                const SizedBox(height: 6),
                ProfileAssistantStatusChip(
                  label: statusLabel!,
                  color: statusColor ?? context.palette.textSecondary,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ProfileAssistantStatusChip extends StatelessWidget {
  const ProfileAssistantStatusChip({
    required this.label,
    required this.color,
    super.key,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: context.typography.cardSubtitle.copyWith(
            color: color,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
