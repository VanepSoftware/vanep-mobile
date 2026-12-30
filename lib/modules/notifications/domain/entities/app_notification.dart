import 'package:equatable/equatable.dart';

class AppNotification extends Equatable {
  const AppNotification({
    required this.token,
    required this.title,
    required this.body,
    required this.createdAt,
    this.readAt,
    this.data = const {},
  });

  final String token;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  /// The push data (`deeplink`, `type` and the older keys such as
  /// `proposalToken`): tapping the notification opens the same screen as the
  /// push.
  final Map<String, Object?> data;

  bool get isUnread => readAt == null;

  AppNotification markedRead(DateTime at) => AppNotification(
    token: token,
    title: title,
    body: body,
    createdAt: createdAt,
    readAt: readAt ?? at,
    data: data,
  );

  @override
  List<Object?> get props => [token, title, body, createdAt, readAt, data];
}

class NotificationPage extends Equatable {
  const NotificationPage({required this.items, required this.isLast});

  final List<AppNotification> items;
  final bool isLast;

  @override
  List<Object?> get props => [items, isLast];
}
