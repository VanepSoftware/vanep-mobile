abstract class Conversation {
  String get token;

  String get driverToken;

  String get driverName;

  String get clientName;

  DateTime? get lastMessageAt;

  Conversation withLastMessageAt(DateTime lastMessageAt);
}
