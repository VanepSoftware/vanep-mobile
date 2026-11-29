## Phase 1 (branch name: [fix/VAN-108-chat-realtime-connection])

> Single phase by team decision (see `design.md` → "Single-phase delivery"). Depends on the API `chat-realtime-connection` change being deployed before release. Until then, develop against the API branch running locally.

### 1. Preparation

- [x] 1.1 Read `constitution.md`, this change's `proposal.md`, `design.md` and spec, and the API change `chat-realtime-connection` in `vanep-api-java`
- [x] 1.2 Create branch `fix/VAN-108-chat-realtime-connection` from up-to-date `main`
- [x] 1.3 Add `connectivity_plus` to `pubspec.yaml` (and `fake_async` to `dev_dependencies` if it is not there yet). Run `make install`

### 2. Tests first (R05, R36)

- [x] 2.1 `reconnect_delay_test.dart`: `reconnectDelayFor(n)` returns 1s, 2s, 4s, 8s, 16s, 30s, 30s… with no randomness
- [x] 2.2 `realtime_connection_machine_test.dart` (`fake_async`, mocked `StompClient` factory, `ErrorReporter` and `AccessTokenSource`):
  - a drop after connected never calls `deactivate()` and moves to `waitingToReconnect` (VAN-108)
  - `error` + `done` for the same drop schedule one reconnection
  - callbacks from a stale client are ignored
  - `stop()` while connected calls `deactivate()` once
  - a `StompBadStateException` thrown by `deactivate()` is reported as non-fatal and ends in `disconnected`
  - waits follow 1/2/4/8/16/30s, and reset after CONNECTED
  - `onConnectivityRestored()` and `onForeground()` retry immediately without advancing the counter
  - a drop before CONNECTED refreshes the token on the next attempt, once per streak
  - the `StompConfig` requests 10s heartbeats in both directions
  - `reestablished` fires on every CONNECTED after the first
- [x] 2.3 `conversation_events_datasource_test.dart`: subscribes once to `/user/queue/conversation-events`, parses `{conversationToken, message}` and ignores malformed frames
- [x] 2.4 `chat_realtime_session_test.dart`:
  - session start in foreground starts the connection
  - session end stops it
  - background stops it after 30s, and not at 10s when the app resumes in between
  - resume starts it or retries
  - connectivity restored calls `onConnectivityRestored()`
- [x] 2.5 `composite_session_lifecycle_observer_test.dart`: forwards both callbacks to every observer, and one observer throwing does not stop the others
- [x] 2.6 Repository and use-case tests: `watchConversation(token)` filters the shared stream; `watchConversationEvents()` exposes it all; `ListConversationMessagesAfter` maps 200 to messages and 404 to `ConversationFailure.messageNotFound`
- [x] 2.7 `chat_cubit_test.dart` (`bloc_test`):
  - an event for another conversation is ignored
  - `reestablished` requests a delta after the newest message and merges it in order
  - it repeats while a call returns 100
  - with no messages or on 404, it reloads the latest page
  - its own message, received by REST and by event, appears once
  - it sets and clears the open conversation token
- [x] 2.8 `conversations_inbox_cubit_test.dart`: an event moves a known conversation to the top with the new `lastMessageAt`; an unknown conversation triggers a reload; `reestablished` triggers a reload
- [x] 2.9 `merge_conversation_messages` test: dedupe by token, sort by `sentAt`
- [x] 2.10 `push_message_router_test.dart`: a chat push for the open conversation is not shown; one for another conversation is shown; other push types are unchanged

### 3. Core contracts

- [x] 3.1 Non-fatal error reporting is a function (`ReportRealtimeError`), like the push module's `ReportPushError`, wired in `main.dart` to `FirebaseCrashlytics.recordError` (non-fatal) — no new contract needed
- [x] 3.2 `CompositeSessionLifecycleObserver` in `lib/core/session`. Register it as the `SessionLifecycleObserver`, holding `PushDeviceSession` and `ChatRealtimeSession`. Adjust `push_notifications_container.dart` so it registers its observer into the composite instead of as the only one

### 4. Connection

- [x] 4.1 `reconnectDelayFor` and `RealtimeConnectionMachine` under `conversations/data/realtime/` (D2, D3, D4). No `_` private methods (R08)
- [x] 4.2 `ConversationEventsDataSource` replaces `ConversationRealtimeDataSource`, which is deleted (R43), along with `conversationTopic`. Reuse `tryReadConversationMessageFrame` for the inner message
- [x] 4.3 `ChatRealtimeSession` (D5) with `AppLifecycleListener` and `Connectivity().onConnectivityChanged`, and a 30s background timer that is injected for tests
- [x] 4.4 `conversations_container.dart`: register the machine, the datasource and the session as singletons

### 5. Domain and data

- [x] 5.1 Domain: a `ConversationEvent` value object (token + message); replace `ConversationRealtimeEvent` where it no longer fits, keeping a single representation (R06a); the `OpenConversationTracker` contract. An unknown delta anchor reuses `ConversationNotFoundFailure` instead of a new failure type
- [x] 5.2 `ConversationRepository`: `watchConversationEvents()`, `watchReconnections()` (or reestablished events in the same stream, whichever reads better) and `listMessagesAfter(token, afterToken)`
- [x] 5.3 `ConversationRemoteDataSource.listMessagesAfter` → `GET /api/conversations/{token}/messages?after=`
- [x] 5.4 Use cases `WatchConversationEvents` and `ListConversationMessagesAfter`. `WatchConversation` filters by token
- [x] 5.5 The `OpenConversationTracker` implementation (a singleton in the conversations container)

### 6. Presentation and push

- [x] 6.1 `ChatCubit`: consume `ConversationEvent`, sync by delta on reconnect (D6), set and clear the open conversation
- [x] 6.2 `mergeConversationMessages`: dedupe by token (D8)
- [x] 6.3 `ConversationsInboxCubit`: subscribe to events and reconnects (D7), cancel in `close()`
- [x] 6.4 `PushMessageRouter`: inject `OpenConversationTracker` and skip the local notification for the open conversation (D9). Wire it in `push_notifications_container.dart`

### 7. Verification

- [x] 7.1 `make lint` and `make test`
- [ ] 7.2 Manual run on the `Pixel_9a` emulator against the API branch, with two accounts (client and driver):
  - live message both ways
  - inbox reorders
  - airplane mode on and off, without a crash and with a reconnect
  - API restart: reconnects, and the waits follow the backoff in the logs
  - 10s in background keeps the connection; 30s+ closes it
  - a push arrives while closed; resume syncs only the missing messages
  - no local notification for the open conversation
  - sign-out closes the socket
- [x] 7.3 Stop and wait for developer sign-off before committing (R27a)
- [ ] 7.4 Record screenshots and video of the scenarios in 7.2 and upload them to `pr-assets` under `van-108/` (R13a)
- [ ] 7.5 Open the PR: `fix(VAN-108): ...`, linking the API PR and noting that the API must be deployed first
