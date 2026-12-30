import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/usecases/push_message_router.dart';

/// Opens the screen of a tapped notification the same way as its push: the
/// `deeplink`, else the `type`. The shell on screen opens the target from the
/// root, so the notifications page closes on the way.
void openNotificationTarget(
  AppNotification notification, {
  required ResolvePushTarget resolveTarget,
  required OpenPushTarget openTarget,
}) {
  final target = resolveTarget(notification.data);
  if (target != null) openTarget(target);
}
