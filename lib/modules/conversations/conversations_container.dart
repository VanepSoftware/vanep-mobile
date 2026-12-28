import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:vanep_mobile/core/environment/environment.dart';
import 'package:vanep_mobile/core/network/access_token_source.dart';
import 'package:vanep_mobile/core/network/dio_client.dart';
import 'package:vanep_mobile/core/session/composite_session_lifecycle_observer.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/conversation_events_datasource.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/conversation_remote_datasource.dart';
import 'package:vanep_mobile/modules/conversations/data/datasources/in_memory_open_conversation_tracker.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/chat_realtime_session.dart';
import 'package:vanep_mobile/modules/conversations/data/realtime/realtime_connection_machine.dart';
import 'package:vanep_mobile/modules/conversations/data/repositories/conversation_repository_impl.dart';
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
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_client_service_requests.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_proposal_versions.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/list_driver_service_requests.dart';

void registerConversationsDependencies(
  GetIt getIt, {
  required ReportRealtimeError reportError,
  required Stream<bool> foregroundChanges,
  required Stream<bool> reachabilityChanges,
}) {
  final environment = getIt<Environment>();
  final events = ConversationEventsDataSource(
    webSocketUrl: environment.conversationsWebSocketUrl,
    accessTokens: getIt<AccessTokenSource>(),
    reportError: reportError,
  );

  getIt
    ..registerSingleton<ConversationRemoteDataSource>(
      ConversationRemoteDataSource(
        dio: getIt<Dio>(instanceName: authenticatedDioName),
        environment: environment,
      ),
    )
    ..registerSingleton<ConversationEventsDataSource>(events)
    ..registerSingleton<OpenConversationTracker>(
      InMemoryOpenConversationTracker(),
    )
    ..registerSingleton<ConversationRepository>(
      ConversationRepositoryImpl(
        remote: getIt<ConversationRemoteDataSource>(),
        realtime: getIt<ConversationEventsDataSource>(),
      ),
    )
    ..registerFactory<ListMyConversations>(
      () => ListMyConversations(getIt<ConversationRepository>()),
    )
    ..registerFactory<ListConversationMessages>(
      () => ListConversationMessages(getIt<ConversationRepository>()),
    )
    ..registerFactory<SendConversationMessage>(
      () => SendConversationMessage(getIt<ConversationRepository>()),
    )
    ..registerFactory<WatchConversation>(
      () => WatchConversation(getIt<ConversationRepository>()),
    )
    ..registerFactory<WatchConversationEvents>(
      () => WatchConversationEvents(getIt<ConversationRepository>()),
    )
    ..registerFactory<WatchNegotiationChanges>(
      () => WatchNegotiationChanges(getIt<ConversationRepository>()),
    )
    ..registerFactory<ListConversationMessagesAfter>(
      () => ListConversationMessagesAfter(getIt<ConversationRepository>()),
    )
    ..registerFactoryParam<ChatCubit, String, void>(
      (conversationToken, _) => ChatCubit(
        listConversationMessages: getIt<ListConversationMessages>(),
        sendConversationMessage: getIt<SendConversationMessage>(),
        watchConversation: getIt<WatchConversation>(),
        listConversationMessagesAfter: getIt<ListConversationMessagesAfter>(),
        openConversationTracker: getIt<OpenConversationTracker>(),
        conversationToken: conversationToken,
      ),
    )
    ..registerFactory<FindConversationNegotiation<ClientServiceRequest>>(
      () => FindConversationNegotiation(
        listRequests: getIt<ListClientServiceRequests>().call,
        listVersions: getIt<ListClientProposalVersions>().call,
      ),
    )
    ..registerFactoryParam<
      NegotiationTimelineCubit<ClientServiceRequest>,
      String,
      void
    >(
      (conversationToken, _) => NegotiationTimelineCubit(
        conversationToken: conversationToken,
        findNegotiation:
            getIt<FindConversationNegotiation<ClientServiceRequest>>(),
      ),
    )
    ..registerFactory<FindConversationNegotiation<DriverServiceRequest>>(
      () => FindConversationNegotiation(
        listRequests: getIt<ListDriverServiceRequests>().call,
        listVersions: getIt<ListDriverProposalVersions>().call,
      ),
    )
    ..registerFactoryParam<
      NegotiationTimelineCubit<DriverServiceRequest>,
      String,
      void
    >(
      (conversationToken, _) => NegotiationTimelineCubit(
        conversationToken: conversationToken,
        findNegotiation:
            getIt<FindConversationNegotiation<DriverServiceRequest>>(),
      ),
    )
    ..registerFactory<ConversationsInboxCubit>(
      () => ConversationsInboxCubit(
        listMyConversations: getIt<ListMyConversations>(),
        watchConversationEvents: getIt<WatchConversationEvents>(),
      ),
    );

  getIt<CompositeSessionLifecycleObserver>().add(
    ChatRealtimeSession(
      connection: events.connection,
      foregroundChanges: foregroundChanges,
      reachabilityChanges: reachabilityChanges,
    ),
  );
}
