## ADDED Requirements

### Requirement: Notifications are grouped by day
The page SHALL show the notifications, newest first, in one card per group: "Hoje", "Ontem", "Esta semana" (2 to 6 days ago) and "Mais antigas" (7 days ago or more), by the local calendar day. A group without notifications MUST NOT appear.

#### Scenario: Around midnight
- **WHEN** it is 00:10 and a notification arrived at 23:50
- **THEN** it is under "Ontem"

#### Scenario: Six and seven days ago
- **WHEN** one notification is six calendar days old and another is seven
- **THEN** the first is under "Esta semana" and the second under "Mais antigas"

#### Scenario: Next page
- **WHEN** the next page brings notifications of a group already on screen
- **THEN** they join that group, without a second header

### Requirement: The time is short
Each row SHALL show the hour for today and yesterday, the short weekday for this week, and the day and month for older ones, with the year only when it is not the current one.

#### Scenario: Times
- **WHEN** it is 2026-12-29 and the notifications are from today at 09:12, from 2026-12-25, from 2026-12-10 and from 2025-12-27
- **THEN** the rows show `9:12`, `sex.`, `10/12` and `27/12/25`

### Requirement: Each subject has its icon
Each row SHALL have the icon of its subject, given by the type's prefix, and a type the app does not know SHALL show the bell.

#### Scenario: Type newer than the app
- **WHEN** a notification has the type `SERVICE_REQUEST_EXPIRING`
- **THEN** it shows the negotiation icon

#### Scenario: Transport start
- **WHEN** a notification has the type `CONTRACT_STARTED`
- **THEN** it shows the van icon, and not the contract one

#### Scenario: Unknown type
- **WHEN** a notification has no type or an unknown one
- **THEN** it shows the bell icon and still opens by its link

### Requirement: Unread notifications stand out and can be cleared
An unread row SHALL have a blue icon, a bold title and a dot on the right announced as "Não lida", on the line of the title and with the time below it. On a read row the time takes the place of the dot. While anything is unread, the app bar SHALL have an icon labelled "Marcar todas como lidas".

#### Scenario: Mark all as read
- **WHEN** the user taps the icon
- **THEN** the dots and the icon disappear

#### Scenario: Marking fails
- **WHEN** the API refuses to mark all as read
- **THEN** the dots and the icon come back

#### Scenario: Open one
- **WHEN** the user taps an unread notification
- **THEN** it is marked as read and its item opens

### Requirement: Empty, loading and failed states follow the app's pattern
The page SHALL show the bell with "Nenhuma notificação ainda. Avisamos quando algo acontecer com suas propostas e viagens." when there is none, a skeleton in the shape of the groups while loading, and the shared could-not-load view with a retry when it fails.

#### Scenario: No notifications
- **WHEN** the list is empty
- **THEN** the bell and the sentence are centered, the app bar has no icon and pull to refresh works

#### Scenario: Load failed
- **WHEN** the first load fails and the user taps "Tentar novamente"
- **THEN** the skeleton shows and the list is read again

### Requirement: The page is readable in every setting
The page SHALL work in light and dark themes, on a 320 px wide screen and with the system font at 200%, without overflow and without cutting the title.

#### Scenario: Large font on a narrow screen
- **WHEN** the page opens at 320 px with a text scale of 2.0
- **THEN** nothing overflows and the title of each row is whole
