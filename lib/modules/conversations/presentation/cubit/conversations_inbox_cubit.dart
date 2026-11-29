import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_conversation_events.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_state.dart';

class ConversationsInboxCubit extends Cubit<ConversationsInboxState> {
  ConversationsInboxCubit({
    required this.listMyConversations,
    required this.watchConversationEvents,
  }) : super(const ConversationsInboxState());

  final ListMyConversations listMyConversations;
  final WatchConversationEvents watchConversationEvents;

  StreamSubscription<ConversationRealtimeEvent>? realtimeSubscription;

  Future<void> loadConversations() async {
    realtimeSubscription ??= watchConversationEvents().listen(
      applyRealtimeEvent,
    );
    if (state.status != ConversationsInboxStatus.ready) {
      emit(
        const ConversationsInboxState(status: ConversationsInboxStatus.loading),
      );
    }
    final result = await listMyConversations();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ConversationsInboxState(
          status: ConversationsInboxStatus.loadFailed,
          conversations: state.conversations,
          failure: failure,
        ),
        (conversations) => ConversationsInboxState(
          status: ConversationsInboxStatus.ready,
          conversations: conversations,
        ),
      ),
    );
  }

  void applyRealtimeEvent(ConversationRealtimeEvent event) {
    switch (event) {
      case ConversationMessageReceived(
        :final conversationToken,
        :final message,
      ):
        moveConversationToTop(conversationToken, message.sentAt);
      case ConversationRealtimeReconnected():
        unawaited(loadConversations());
    }
  }

  void moveConversationToTop(String conversationToken, DateTime sentAt) {
    if (state.status != ConversationsInboxStatus.ready) return;
    final known = state.conversations
        .where((conversation) => conversation.token == conversationToken)
        .firstOrNull;
    if (known == null) {
      unawaited(loadConversations());
      return;
    }
    emit(
      ConversationsInboxState(
        status: ConversationsInboxStatus.ready,
        conversations: [
          known.withLastMessageAt(sentAt),
          ...state.conversations.where(
            (conversation) => conversation.token != conversationToken,
          ),
        ],
      ),
    );
  }

  @override
  Future<void> close() async {
    await realtimeSubscription?.cancel();
    return super.close();
  }
}
