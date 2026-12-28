import 'package:bloc_test/bloc_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/conversation_events_datasource.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/conversation_remote_datasource.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/repositories/conversation_repository.dart';
import 'package:vanep_mobile/modules/conversations/domain/repositories/open_conversation_tracker.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/find_conversation_negotiation.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_conversation_messages.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_conversation_messages_after.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/send_conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_conversation_events.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_negotiation_changes.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_state.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_state.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_service_requests.dart';

class MockConversationRepository extends Mock
    implements ConversationRepository {}

class MockConversationRemoteDataSource extends Mock
    implements ConversationRemoteDataSource {}

class MockConversationEventsDataSource extends Mock
    implements ConversationEventsDataSource {}

class MockListConversationMessages extends Mock
    implements ListConversationMessages {}

class MockSendConversationMessage extends Mock
    implements SendConversationMessage {}

class MockOpenConversationTracker extends Mock
    implements OpenConversationTracker {}

class MockWatchConversation extends Mock implements WatchConversation {}

class MockWatchConversationEvents extends Mock
    implements WatchConversationEvents {}

class MockListConversationMessagesAfter extends Mock
    implements ListConversationMessagesAfter {}

class MockChatCubit extends MockCubit<ChatState> implements ChatCubit {}

class MockListClientServiceRequests extends Mock
    implements ListClientServiceRequests {}

class MockListClientProposalVersions extends Mock
    implements ListClientProposalVersions {}

class MockFindConversationNegotiation extends Mock
    implements FindConversationNegotiation<ClientServiceRequest> {}

class MockNegotiationTimelineCubit
    extends MockCubit<NegotiationTimelineState<ClientServiceRequest>>
    implements NegotiationTimelineCubit<ClientServiceRequest> {}

class MockListMyConversations extends Mock implements ListMyConversations {}

class MockConversationsInboxCubit extends MockCubit<ConversationsInboxState>
    implements ConversationsInboxCubit {}

MockConversationsInboxCubit readyConversationsCubit([
  List<Conversation> conversations = const [],
]) {
  final cubit = MockConversationsInboxCubit();
  whenListen(
    cubit,
    const Stream<ConversationsInboxState>.empty(),
    initialState: ConversationsInboxState(
      status: ConversationsInboxStatus.ready,
      conversations: conversations,
    ),
  );
  when(() => cubit.loadConversations()).thenAnswer((_) async {});
  return cubit;
}

class MockDriverNegotiationTimelineCubit
    extends MockCubit<NegotiationTimelineState<DriverServiceRequest>>
    implements NegotiationTimelineCubit<DriverServiceRequest> {}

class MockWatchNegotiationChanges extends Mock
    implements WatchNegotiationChanges {}

/// What every screen that refreshes itself listens to; silent by default.
void registerNegotiationChanges(
  GetIt getIt, [
  Stream<void> changes = const Stream<void>.empty(),
]) {
  final watchChanges = MockWatchNegotiationChanges();
  when(watchChanges.call).thenAnswer((_) => changes);
  getIt.registerSingleton<WatchNegotiationChanges>(watchChanges);
}
