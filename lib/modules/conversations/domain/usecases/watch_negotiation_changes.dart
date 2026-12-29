import 'package:vanep_mobile/modules/conversations/domain/repositories/conversation_repository.dart';

/// Emits when a request, proposal or contract of the user changed, and when
/// the connection comes back, since a change may have been missed meanwhile.
class WatchNegotiationChanges {
  const WatchNegotiationChanges(this.repository);

  final ConversationRepository repository;

  Stream<void> call() => repository.watchNegotiationChanges();
}
