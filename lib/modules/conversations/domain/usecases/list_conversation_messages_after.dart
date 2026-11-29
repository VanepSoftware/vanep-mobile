import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/repositories/conversation_repository.dart';

const conversationDeltaPageSize = 100;

class ListConversationMessagesAfter {
  const ListConversationMessagesAfter(this.repository);

  final ConversationRepository repository;

  Future<Result<ConversationFailure, List<ConversationMessage>>> call({
    required String conversationToken,
    required String afterMessageToken,
  }) {
    return repository.listMessagesAfter(
      conversationToken: conversationToken,
      afterMessageToken: afterMessageToken,
    );
  }
}
