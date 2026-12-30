import 'package:vanep_mobile/modules/notifications/domain/entities/app_notification.dart';

final notificationsNow = DateTime(2026, 12, 29, 15);

AppNotification testNotification({
  String token = 'n1',
  String title = 'Nova proposta',
  String body = 'Você recebeu uma proposta',
  DateTime? createdAt,
  String? type,
  bool isRead = false,
}) {
  final created = createdAt ?? DateTime(2026, 12, 29, 9, 12);
  return AppNotification(
    token: token,
    title: title,
    body: body,
    createdAt: created,
    readAt: isRead ? created : null,
    data: {'type': ?type},
  );
}
