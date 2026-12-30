import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/conversations/data/repositories/conversation_repository_impl.dart';
import 'package:vanep_mobile/modules/conversations/domain/failures/conversation_failure.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_negotiation_changes.dart';
import 'package:vanep_mobile/modules/conversations/domain/value_objects/conversation_realtime_event.dart';

import '../conversations_fixtures.dart';
import '../conversations_mocks.dart';

DioException dioFailure(int? status, {Object? body}) {
  final requestOptions = RequestOptions(path: '/api/conversations');
  return DioException(
    requestOptions: requestOptions,
    response: status == null
        ? null
        : Response<Object?>(
            requestOptions: requestOptions,
            statusCode: status,
            data: body,
          ),
  );
}

void main() {
  late MockConversationRemoteDataSource remote;
  late MockConversationEventsDataSource realtime;
  late ConversationRepositoryImpl repository;

  setUp(() {
    remote = MockConversationRemoteDataSource();
    realtime = MockConversationEventsDataSource();
    repository = ConversationRepositoryImpl(remote: remote, realtime: realtime);
  });

  final failuresByError = <(int?, Object?, ConversationFailure)>[
    (null, null, const ConversationNetworkFailure()),
    (
      400,
      {'code': 'validation.failed'},
      const ConversationMessageRejectedFailure(),
    ),
    (403, {'code': 'auth.forbidden'}, const ConversationForbiddenFailure()),
    (
      404,
      {'code': 'conversation.not_found'},
      const ConversationNotFoundFailure(),
    ),
    (500, {'code': 'internal.error'}, const ConversationUnexpectedFailure()),
    (404, {'code': 'unknown.code'}, const ConversationUnexpectedFailure()),
  ];
  for (final (status, body, expected) in failuresByError) {
    test('($status, $body) maps to ${expected.runtimeType}', () async {
      when(
        () =>
            remote.sendMessage(conversationToken: 'conversation-1', body: 'Oi'),
      ).thenThrow(dioFailure(status, body: body));

      final result = await repository.sendMessage(
        conversationToken: 'conversation-1',
        body: 'Oi',
      );

      expect(result.errorOrNull, expected);
    });
  }

  test('a malformed payload maps to an unexpected failure', () async {
    when(remote.listMyConversations).thenThrow(const FormatException('bad'));

    final result = await repository.listMyConversations();

    expect(result.errorOrNull, const ConversationUnexpectedFailure());
  });

  test('watchNegotiationChanges forwards every signal', () {
    when(() => realtime.negotiationChanges)
        .thenAnswer((_) => Stream<void>.value(null));

    expect(
      WatchNegotiationChanges(repository)(),
      emitsInOrder([null, emitsDone]),
    );
  });

  test('watchEvents forwards every realtime event', () {
    final received = ConversationMessageReceived(
      'conversation-2',
      testDriverMessage,
    );
    when(() => realtime.events).thenAnswer((_) => Stream.value(received));

    expect(repository.watchEvents(), emitsInOrder([received, emitsDone]));
  });

  test(
    'watchConversation keeps only its conversation and the reconnections',
    () {
      final mine = ConversationMessageReceived(
        'conversation-1',
        testDriverMessage,
      );
      final other = ConversationMessageReceived(
        'conversation-2',
        testClientMessage,
      );
      when(() => realtime.events).thenAnswer(
        (_) => Stream.fromIterable([
          other,
          mine,
          const ConversationRealtimeReconnected(),
        ]),
      );

      expect(
        repository.watchConversation('conversation-1'),
        emitsInOrder([
          mine,
          const ConversationRealtimeReconnected(),
          emitsDone,
        ]),
      );
    },
  );

  test(
    'listMessagesAfter asks the remote for the messages after the anchor',
    () async {
      when(
        () => remote.listMessagesAfter(
          conversationToken: 'conversation-1',
          afterMessageToken: 'message-1',
        ),
      ).thenAnswer((_) async => [testDriverMessage]);

      final result = await repository.listMessagesAfter(
        conversationToken: 'conversation-1',
        afterMessageToken: 'message-1',
      );

      expect(result.valueOrNull, [testDriverMessage]);
    },
  );

  test('listMessagesAfter maps an unknown anchor to not found', () async {
    when(
      () => remote.listMessagesAfter(
        conversationToken: 'conversation-1',
        afterMessageToken: 'gone',
      ),
    ).thenThrow(dioFailure(404, body: {'code': 'conversation.not_found'}));

    final result = await repository.listMessagesAfter(
      conversationToken: 'conversation-1',
      afterMessageToken: 'gone',
    );

    expect(result.errorOrNull, const ConversationNotFoundFailure());
  });
}
