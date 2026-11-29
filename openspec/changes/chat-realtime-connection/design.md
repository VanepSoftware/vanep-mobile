## Context

Today `ChatCubit.watchConversationEvents` calls `WatchConversation`, which asks `ConversationRealtimeDataSource.watchConversation(token)` for a stream. Each stream builds a `ConversationRealtimeConnection` with its own `StompClient`. The connection:

- **Lives only while the chat page listens.** `onListen` starts it and `onCancel` stops it.
- **Reconnects by hand.** `handleConnectionLost` calls `deactivate()` and then waits 5s. The library's `reconnectDelay` is zero because the handshake headers are fixed when the client is built, and every attempt needs the current token.
- **Has no heartbeat**, and reacts to neither connectivity nor app lifecycle.
- **Reloads the latest page** on `ConversationRealtimeReconnected`.

The VAN-108 crash path: `onWebSocketDone` → `handleConnectionLost` → `deactivate()` → `StompHandler.dispose` → `_disconnectFromStomp` → `_transmit` on a closed channel → `StompBadStateException`. The exception is thrown from inside the socket's done callback, outside any `try`, and `PlatformDispatcher.onError` records it as fatal.

What exists and is reused:

- **`SessionLifecycleObserver`** (`lib/core/session`): `onSessionStarted` and `onSessionEnding`, called by `AuthCubit`. Only `PushDeviceSession` is registered, as the single `SessionLifecycleObserver`.
- **`AccessTokenSource`**: `readAccessToken` and `refreshAccessToken`.
- **The push pipeline:** `PushMessageRouter.showForegroundMessage`, plus `pushConversationTokenKey`, which chat pushes already carry.
- **The chat's merge logic:** `mergeConversationMessages`, already used by `ChatCubit` to merge pages and events.
- **The existing message parsing:** `tryReadConversationMessageFrame` and `ConversationMessageDto`.

The API side is the `chat-realtime-connection` change in `vanep-api-java`:

- the user queue `/user/queue/conversation-events`, whose events carry `{conversationToken, message}`
- 10s heartbeats
- `GET /api/conversations/{token}/messages?after=` returning up to 100 messages, oldest first, or 404 for an unknown anchor

## Goals / Non-Goals

**Goals:**

- Remove the VAN-108 crash by construction, not by a catch around one call.
- One connection per user, owned by one object with explicit states.
- Predictable, testable reconnection: fixed backoff, no randomness, injected timers.
- Close the socket in background and rely on FCM there.
- Sync only what was missed after a reconnect.

**Non-Goals:**

- Unread counts, typing indicator, read receipts, an offline send queue.
- Changes to sending (it stays REST through `Dio`).
- Removing the API's legacy topic.

## Decisions

### D1 — An app-scoped connection, separate from the pages

The connection is split in three pieces, so each stays small and testable (R38).

- **`RealtimeConnectionMachine`** (data layer, `conversations/data/realtime/`): owns the state, the current `StompClient`, the reconnect timer and the backoff counter. Its inputs are `start()`, `stop()`, `onConnectivityRestored()` and `onForeground()`, plus the STOMP callbacks. It emits the received frames and the `established` / `reestablished` signals. It knows nothing about Flutter lifecycle or conversations.
- **`ConversationEventsDataSource`** (replaces `ConversationRealtimeDataSource`): subscribes the machine to `/user/queue/conversation-events`, parses each frame into a `ConversationEvent` (`conversationToken` plus `ConversationMessage`) and exposes it on one broadcast stream, along with the `reconnected` signal.
- **`ChatRealtimeSession`**: a `SessionLifecycleObserver` that also listens to `AppLifecycleListener` and `connectivity_plus`. It is the only place where session, lifecycle and network turn into machine inputs.

The repository contract keeps a per-conversation entry point for the chat:

- `watchConversation(token)` filters the shared stream by token.
- A new `watchConversationEvents()` serves the inbox.

`ChatCubit` and `ConversationsInboxCubit` keep depending only on use cases and the repository contract (R01, R07).

**Alternative rejected:** keep the per-conversation stream and share one `StompClient` behind it, with reference counting. That still ties the connection to the pages and leaves the inbox without events.

### D2 — The state machine owns the only client reference

```
             start / foreground                 CONNECTED frame
 disconnected ───────────────────▶ connecting ───────────────────▶ connected
      ▲                               │  ▲                            │
      │ stop / background+30s         │  │ timer fired, or            │ done / error /
      │ (from any state)              │  │ network back / foreground  │ heartbeat lost
      │                     drop      ▼  │                            ▼
      └──────────────────────── waitingToReconnect ◀──────────────────┘
```

Rules that remove the crash:

1. **A drop never calls `deactivate()`.** On `onWebSocketDone` or `onWebSocketError`, the socket is already gone. The machine drops its reference and moves to `waitingToReconnect`. Sending DISCONNECT through a dead channel is exactly VAN-108.
2. **Stale callbacks are ignored.** Each attempt gets an increasing `attemptId`. A callback whose client is no longer the current one is a no-op. This also covers `error` and `done` both firing for the same drop: only the first one moves the state.
3. **`stop()` is the only path that calls `deactivate()`**, and only on a client in `connecting` or `connected`. The call is wrapped. `StompBadStateException` and any other error go to `ErrorReporter.recordNonFatal`, and the state still becomes `disconnected`.
4. **Every attempt builds a new `StompClient` with the current token.** The library's own reconnect stays off (`reconnectDelay: Duration.zero`), because its handshake headers are fixed when the client is built. This keeps the current, correct reason for driving reconnection ourselves.

### D3 — Deterministic exponential backoff

Delay for failure `n` (0-based) = `min(1s × 2^n, 30s)`. That gives 1s, 2s, 4s, 8s, 16s, then 30s from then on. The sequence resets to 0 when a CONNECTED frame arrives. The delays are a pure function, `reconnectDelayFor(int failureCount)`, unit-tested on its own. The timer is injected, so the tests use `fake_async`.

- **Immediate retry:** `onConnectivityRestored()` and `onForeground()` in `waitingToReconnect` cancel the timer and connect now, without incrementing the counter. A user who toggles airplane mode does not wait 30s.
- **Token:** if an attempt drops before CONNECTED and the current failure streak has not refreshed the token yet, the next attempt calls `refreshAccessToken()`. This is the logic that exists today, moved into the machine.
- **No randomness, by product decision.** The trade-off: after an API restart, every client retries at the same instants. That is accepted with one API instance and the current user base, and recorded in the API design.

### D4 — Heartbeat

`StompConfig(heartbeatOutgoing: 10s, heartbeatIncoming: 10s)`. `stomp_dart_client` closes the socket when incoming heartbeats stop, and that arrives as a normal `onWebSocketDone`, so it goes through the same drop path (D2.1). No custom ping.

### D5 — App lifecycle and network

`ChatRealtimeSession` keeps two facts, `signedIn` and `inForeground`, and drives the machine from them:

| Event | Action |
|---|---|
| `onSessionStarted` | `signedIn = true`. If in foreground, `start()` |
| `onSessionEnding` | `signedIn = false`, `stop()`. It runs while the token is still valid, so no reconnection fires after sign-out |
| `AppLifecycleState.paused`/`hidden` | Start a 30s background timer. When it fires, `stop()` |
| `AppLifecycleState.resumed` | Cancel the background timer. If signed in: `start()` when disconnected, `onForeground()` when waiting |
| Connectivity goes from none to any | `onConnectivityRestored()` |

**Why 30s:** it absorbs short trips out of the app (camera, file picker, a quick app switch) without a reconnect and a resync.

**Why no HTTP polling in background:** Android and iOS suspend background execution, so polling would be unreliable and drain the battery. FCM is already sent for every chat message (`NotificationEventListener.notifyMessageSent` on the API). On resume, D6 syncs whatever arrived.

The session observer becomes a list. A `CompositeSessionLifecycleObserver` in `lib/core/session` forwards to every registered observer: `PushDeviceSession` and `ChatRealtimeSession`. `AuthCubit` keeps receiving a single `SessionLifecycleObserver`. Errors in one observer do not stop the others.

### D6 — Sync after reconnect, by delta

The machine emits `reestablished` on every CONNECTED after the first one in a session, including the first connection after a resume.

- **`ChatCubit`:** it takes the token of its newest message and calls a new `ListConversationMessagesAfter` use case. It merges the result with `mergeConversationMessages` and repeats while a call returns 100 messages. With no messages, or on 404 (`ConversationFailure.messageNotFound`), it falls back to `loadLatestMessages()`.
- **`ConversationsInboxCubit`:** it reloads with `loadConversations()`.

A chat page opened while connected loads the latest page as it does today, with no delta.

### D7 — The inbox reacts to events

`ConversationsInboxCubit` subscribes to `watchConversationEvents()`.

- **Known conversation:** it updates `lastMessageAt` from the event and moves the conversation to the top.
- **Unknown conversation** (a new one, opened by a client): it calls `loadConversations()`, because the event does not carry the counterpart's name.

### D8 — Deduplication by token

`mergeConversationMessages` becomes the single owner of message identity (R06a). It merges by message token, keeps the newest copy, and sorts by `sentAt`. Its current behavior is confirmed by tests, and extended if it does not already dedupe. The send response, the socket event and the delta all go through it.

### D9 — No push alert for the open conversation

A new domain contract, `OpenConversationTracker`, with `String? get openConversationToken`, is implemented in the conversations module. `ChatCubit` sets the token when the page opens and clears it in `close()`. `PushMessageRouter` receives it by injection (R07). In `showForegroundMessage`, it skips `display.show` when the push carries `conversationToken` equal to the open one. The router depends on the contract, not on the conversations module (R02).

### D10 — Non-fatal error reporting

A small contract in `lib/core/crash_reporting`, `ErrorReporter.recordNonFatal(Object error, StackTrace stackTrace)`, is implemented over `FirebaseCrashlytics.recordError(..., fatal: false)`. The machine depends on the contract, and tests mock it.

### Flow

```
 AuthCubit ─session──▶ CompositeSessionLifecycleObserver ─┬─▶ PushDeviceSession
                                                           └─▶ ChatRealtimeSession ◀─ AppLifecycleListener
                                                                       │            ◀─ connectivity_plus
                                                                       ▼
                                                           RealtimeConnectionMachine (1 StompClient)
                                                                       │ /user/queue/conversation-events
                                                                       ▼
                                                           ConversationEventsDataSource (broadcast)
                                                              │                         │
                                         watchConversation(t) ▼                         ▼ watchConversationEvents()
                                                          ChatCubit             ConversationsInboxCubit
                                     reestablished → delta ?after=          reestablished → reload /me
                                     sets OpenConversationTracker ─────────▶ PushMessageRouter skips own alert
```

## Risks / Trade-offs

- **[The connection stays open longer]** Today it opens only on the chat page. Now it stays open the whole time the app is in the foreground. → One socket with a heartbeat frame every 10s is cheap, and it replaces N sockets. It closes 30s into background.
- **[Synchronized retries after an API restart]** That comes from the fixed backoff. → Accepted by product decision (D3).
- **[JWT expires while connected]** The API validates the token only at the handshake. → Sending stays REST, behind the refreshing interceptor. Each resume and each reconnect uses the current token.
- **[The API is rolled back after this build ships]** The old API rejects the subscription to the user queue. → The machine treats the ERROR frame as a drop and stays at the 30s cap. The chat keeps working through REST, and pushes keep arriving. The API is deployed first.
- **[`connectivity_plus` reports a network that has no internet]** → It only triggers an early attempt. A failed attempt falls back to the backoff.

## Migration Plan

1. The API change is deployed.
2. This build is released. Old builds keep using the legacy topic, which the API still publishes to.
3. Removing the legacy topic is a later API change, once this build is the minimum supported.

**Rollback:** ship the previous build. The API keeps supporting it.

## Open Questions

None blocking.

## Single-phase delivery

By team decision, this change ships as **one phase**: one branch and one PR, not split into the R16–R23 layered phases. This consciously breaks two rules:

- **R20:** the `OpenConversationTracker`, `ErrorReporter` and session-composite contracts ship with their implementations.
- **R23:** the estimate is ~650 production lines and ~10 new files.

The reason: the crash fix is the state machine itself, and splitting it would ship either a half-working connection or a throwaway hotfix first. R05 (test-first), R13a (evidence) and R27a (developer sign-off before commit) still apply in full.

### Phased delivery (R16–R23)
| Phase | Contents | Depends on | Parallel with |
|----|----------|------------|---------------|
| 1 | Error reporter and session composite, state machine and backoff, events datasource, lifecycle session, chat and inbox wiring, delta sync, dedupe, push suppression | API `chat-realtime-connection` deployed (local stubs are fine while it is not) | API `chat-realtime-connection` |
