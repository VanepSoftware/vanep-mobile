## ADDED Requirements

### Requirement: One realtime connection per signed-in user

The app MUST keep at most one STOMP connection to `/api/ws` per signed-in user, shared by every screen. The connection MUST be opened when a session starts while the app is in the foreground, and MUST be closed when the session ends. It MUST subscribe once to `/user/queue/conversation-events` and MUST route each received event, by its `conversationToken`, to every listener of that conversation and to the conversations list. Opening or closing a chat page MUST NOT open or close the connection.

#### Scenario: Two chats share one connection

- **WHEN** the user opens a chat, goes back and opens another chat
- **THEN** only one STOMP connection exists during the whole flow

#### Scenario: An event reaches the open chat

- **WHEN** a conversation event arrives for the conversation shown on the chat page
- **THEN** the chat shows the message

#### Scenario: An event for another conversation does not reach the open chat

- **WHEN** a conversation event arrives for a conversation other than the one on screen
- **THEN** the open chat does not change
- **AND** the conversations list moves that conversation to the top

#### Scenario: Signing out closes the connection

- **WHEN** the user signs out
- **THEN** the connection is closed before the session token is revoked and no reconnection is scheduled

### Requirement: Connection drops never crash the app

The connection MUST be driven by a single state machine with the states `disconnected`, `connecting`, `connected` and `waitingToReconnect`, which owns the only reference to the current STOMP client. When the socket reports an error or closes, the app MUST release the client without sending a DISCONNECT frame through it. Any exception raised while closing a client that the app itself closes MUST be caught and reported to Crashlytics as non-fatal. No connection failure MUST reach the user as a crash.

#### Scenario: The socket drops (VAN-108)

- **WHEN** the socket closes unexpectedly while connected
- **THEN** the app does not crash
- **AND** the state becomes `waitingToReconnect`

#### Scenario: Closing an already closed client

- **WHEN** the app closes the connection and the client throws `StompBadStateException`
- **THEN** the exception is recorded as non-fatal and the state becomes `disconnected`

#### Scenario: Duplicate drop signals

- **WHEN** both the error and the done callbacks fire for the same drop
- **THEN** exactly one reconnection is scheduled

### Requirement: Reconnection uses a deterministic backoff

After a drop, the app MUST wait before the next attempt following the fixed sequence 1s, 2s, 4s, 8s, 16s, and then 30s for every further attempt, with no random component. A successful connection MUST reset the sequence. When the device regains network connectivity, or the app returns to the foreground while `waitingToReconnect`, the app MUST cancel the wait and attempt immediately without advancing the sequence. When an attempt fails before the server confirms the connection, the next attempt MUST use a refreshed access token, at most once per failure streak. Every attempt MUST use the current access token.

#### Scenario: Consecutive failures

- **WHEN** seven consecutive attempts fail
- **THEN** the waits between them are 1s, 2s, 4s, 8s, 16s and 30s

#### Scenario: The sequence resets after a success

- **WHEN** the connection succeeds after three failures and later drops
- **THEN** the next wait is 1s

#### Scenario: The network comes back

- **WHEN** the app is waiting 16s to reconnect and the device regains connectivity
- **THEN** the app attempts to connect immediately

#### Scenario: An expired token

- **WHEN** an attempt is refused before the server confirms the connection
- **THEN** the next attempt refreshes the access token first

### Requirement: The connection exchanges heartbeats

The STOMP client MUST request 10-second heartbeats in both directions. A connection that stops receiving heartbeats MUST be treated as a drop.

#### Scenario: A silent connection is detected

- **WHEN** the server stops sending heartbeats and frames
- **THEN** the app treats the connection as dropped and schedules a reconnection

### Requirement: The connection follows the app lifecycle

When the app goes to background, the app MUST close the connection 30 seconds later unless the app returned to the foreground in the meantime. While the app is in background or closed, the app MUST NOT reconnect. Chat messages reach the user through the existing FCM push. When the app returns to the foreground with a signed-in user, the app MUST connect immediately.

#### Scenario: A quick app switch keeps the connection

- **WHEN** the app goes to background and returns 10 seconds later
- **THEN** the same connection is still open

#### Scenario: Background closes the connection

- **WHEN** the app stays in background for 30 seconds
- **THEN** the connection is closed and no reconnection is scheduled

#### Scenario: Resume reconnects

- **WHEN** the app returns to the foreground after the connection was closed
- **THEN** the app connects immediately

### Requirement: Missed messages are synced after reconnecting

Every time the connection is established after the first time in a session, the app MUST sync what was missed. Each open chat MUST request only the messages after the newest message it holds (`GET /api/conversations/{token}/messages?after={messageToken}`), repeating while a call returns 100 messages. When the open chat holds no messages or the API answers 404 for the anchor, the chat MUST reload the latest page. The conversations list MUST reload.

#### Scenario: The chat fetches only what it missed

- **WHEN** the connection is re-established while a chat holding messages up to m3 is open, and m4 and m5 were sent meanwhile
- **THEN** the chat requests messages after m3 and shows m4 and m5 in order

#### Scenario: The anchor is unknown

- **WHEN** the delta request answers 404
- **THEN** the chat reloads the latest page of messages

### Requirement: Each message is shown once

Messages MUST be identified by their token. A message received more than once, through the send response, a conversation event or a delta, MUST appear exactly once, in send-time order.

#### Scenario: The sender's own event

- **WHEN** the user sends a message and then receives the conversation event of that same message
- **THEN** the chat shows the message once

### Requirement: No alert for the conversation on screen

When a chat push arrives while the app is in the foreground, the app MUST NOT show a local notification if the push's `conversationToken` is the conversation currently shown on the chat page. Pushes for other conversations, and every other push type, MUST keep their current behavior.

#### Scenario: Push for the open conversation

- **WHEN** a chat push for the conversation on screen arrives in the foreground
- **THEN** no local notification is shown

#### Scenario: Push for another conversation

- **WHEN** a chat push for another conversation arrives in the foreground
- **THEN** the local notification is shown as today
