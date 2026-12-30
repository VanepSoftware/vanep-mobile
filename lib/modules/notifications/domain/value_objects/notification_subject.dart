enum NotificationSubject {
  chat,
  transport,
  contract,
  negotiation,
  account,
  other,
}

// By prefix, so a type newer than the app still gets the right subject.
NotificationSubject notificationSubjectOf(String type) {
  return switch (type.toUpperCase()) {
    'CHAT_MESSAGE' => NotificationSubject.chat,
    'CONTRACT_STARTED' => NotificationSubject.transport,
    final name when name.startsWith('CONTRACT_') =>
      NotificationSubject.contract,
    final name
        when name.startsWith('PROPOSAL_') ||
            name.startsWith('SERVICE_REQUEST_') =>
      NotificationSubject.negotiation,
    final name when name.startsWith('DRIVER_') => NotificationSubject.account,
    _ => NotificationSubject.other,
  };
}
