import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';
import 'package:vanep_mobile/modules/notifications/domain/value_objects/notification_subject.dart';
import 'package:vanep_mobile/modules/notifications/presentation/formatters/notification_labels.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';

const notificationRowPadding = EdgeInsets.symmetric(
  horizontal: 16,
  vertical: 14,
);

const notificationIconSize = 24.0;

// Centers the icon on the title and the first line of the body.
const notificationIconSlotHeight = 40.0;

// The dot takes the title's line, which leaves the time beside the body.
const notificationTitleLineHeight = 21.0;

class NotificationRow extends StatelessWidget {
  const NotificationRow({
    required this.notification,
    required this.now,
    required this.onTap,
    super.key,
  });

  final AppNotification notification;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isUnread = notification.isUnread;
    final subject = notificationSubjectOf(
      readPushString(notification.data, pushTypeKey),
    );
    // Beside a large font the time would squeeze the title to a few letters.
    final hasLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final time = Text(
      formatNotificationTime(l10n, notification.createdAt, now: now),
      style: context.typography.cardSubtitle.copyWith(fontSize: 12),
    );

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: notificationRowPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                NotificationSubjectIcon(subject: subject, isUnread: isUnread),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        notification.title,
                        style: isUnread
                            ? context.typography.sectionTitle
                            : context.typography.fieldLabel,
                      ),
                      if (notification.body.isNotEmpty)
                        Text(
                          notification.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.typography.cardSubtitle,
                        ),
                      if (hasLargeText) time,
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 2,
                  children: [
                    if (isUnread)
                      SizedBox(
                        height: notificationTitleLineHeight,
                        child: Center(
                          child: Semantics(
                            label: l10n.notificationsUnread,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.palette.action,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!hasLargeText)
                      Padding(
                        padding: EdgeInsets.only(top: isUnread ? 0 : 3),
                        child: time,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NotificationSubjectIcon extends StatelessWidget {
  const NotificationSubjectIcon({
    required this.subject,
    required this.isUnread,
    super.key,
  });

  final NotificationSubject subject;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: notificationIconSlotHeight,
      child: Icon(
        notificationSubjectIcon(subject),
        size: notificationIconSize,
        color: isUnread ? palette.action : palette.avatarGrayText,
      ),
    );
  }
}
