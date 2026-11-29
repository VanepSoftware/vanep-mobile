## Why

The only fatal crash in production (VAN-108, 9 users in 7 days) comes from the chat's realtime layer. When the STOMP socket drops, `ConversationRealtimeConnection.handleConnectionLost` calls `StompClient.deactivate()` on a connection that is already closed. The resulting `StompBadStateException` is thrown from a socket callback that nothing catches.

The crash is a symptom of a weak design:

- one socket per open conversation
- no heartbeat, so half-dead connections go unnoticed
- a fixed 5s retry
- no awareness of the app going to background
- a full history reload on every reconnect

This change replaces that layer with one connection per signed-in user, owned by the app and driven by an explicit state machine. It removes the crash by construction.

## What Changes

- **One realtime connection per signed-in user.** It is opened while the app is in the foreground and the user is signed in, not per chat page. It subscribes once to `/user/queue/conversation-events` and routes each event to whoever listens to that conversation.
- **Explicit connection state machine** (`disconnected → connecting → connected → waitingToReconnect`) with a single owner of the `StompClient`. A dead client is never deactivated again: on a drop, the reference is released. Deactivation of a client the app owns is guarded. **Fixes VAN-108.**
- **Deterministic exponential backoff, no randomness:** 1s, 2s, 4s, 8s, 16s, then 30s for every further attempt. It resets after a successful connection. It skips the wait and retries at once when the network comes back or the app returns to the foreground.
- **10s heartbeats** in both directions, so a dead connection is detected in seconds.
- **App lifecycle:** 30s after the app goes to background, the connection closes. On resume, it reconnects at once and syncs what was missed. While the app is in background or closed, the existing FCM push is the delivery channel.
- **Delta sync on reconnect:** the open chat asks only for messages after the last one it has (`?after=`), and the conversations list reloads. No more full first-page reload.
- **Live conversations list:** the inbox moves a conversation to the top when one of its messages arrives.
- **No duplicate alerts:** a chat push for the conversation currently open on screen is not shown as a local notification.
- **Deduplication by message token** across the REST response, the socket event and the delta.
- New dependency `connectivity_plus`.

**Out of scope:** unread counts, typing indicator, read receipts, offline send queue, and removing the API's legacy topic, which happens in a later change once this build is the minimum supported.

## Capabilities

### New Capabilities
- `chat-realtime-connection`: one app-owned realtime connection per signed-in user. It covers the state machine, deterministic backoff, heartbeat, lifecycle, routing of events to the chat and the inbox, delta sync, deduplication and suppression of the push for the open conversation.

### Modified Capabilities

None in `openspec/specs/`. The live-delivery part of the unarchived `client-driver-chat` change is superseded by this capability.

## Impact

- **Code:**
  - The new connection is app-scoped and session-bound. It lives in the `conversations` module, is registered as a singleton, and listens to `SessionLifecycleObserver` and `AppLifecycleListener`.
  - `ConversationRealtimeDataSource` is rewritten.
  - `ChatCubit` and `ConversationsInboxCubit` consume the routed events.
  - `PushMessageRouter` asks a domain contract which conversation is open.
  - `lib/core/session` gains a composite observer, because the push session is the only observer today.
  - The remote datasource gains the delta call.
- **Dependencies:** `connectivity_plus`.
- **Backend:** depends on the `chat-realtime-connection` change in `vanep-api-java` (user queue, `uid`-named session, heartbeat, `?after=`). That change must be deployed before this build is released.
- **Platforms:** Android and iOS.
