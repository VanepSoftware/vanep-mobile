import 'package:vanep_mobile/modules/conversations/domain/repositories/conversation_repository.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';

class WatchConversationEvents {
  const WatchConversationEvents(this.repository);

  final ConversationRepository repository;

  Stream<ConversationRealtimeEvent> call() => repository.watchEvents();
}
