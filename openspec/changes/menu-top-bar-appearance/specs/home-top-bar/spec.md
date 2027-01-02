## ADDED Requirements

### Requirement: The top bar has the logo
The home top bar of the three roles SHALL show the menu button on the left, the Vanep logo in the middle and the bell on the right, in the light and dark themes. The logo MUST stay in the middle with or without a badge.

#### Scenario: Home
- **WHEN** a family member, a driver or an assistant opens the home
- **THEN** the logo is between the menu button and the bell

### Requirement: The bell shows the unread number
While there are unread notifications, the bell SHALL have a red badge with their number, or "99+" above 99, and SHALL announce it to the screen reader. Without unread notifications the badge MUST NOT appear.

#### Scenario: Unread notifications
- **WHEN** the user has 3 unread notifications
- **THEN** the badge shows "3" and the bell is announced as "Notificações, 3 não lidas"

#### Scenario: None unread
- **WHEN** every notification was read
- **THEN** the bell has no badge

#### Scenario: Limit
- **WHEN** the user has 99 or 100 unread notifications
- **THEN** the badge shows "99" or "99+"

### Requirement: The number stays up to date
The number SHALL be read when the home opens, when the app comes back to the foreground and when the user leaves the notifications page, and for the family and the driver also when a negotiation changes. A failed read SHALL keep the last number, without a message.

#### Scenario: Mark all as read
- **WHEN** the user marks all as read, the API records it and the user goes back to the home
- **THEN** the bell has no badge

#### Scenario: No connection
- **WHEN** the badge shows "3" and the next read fails
- **THEN** it still shows "3"

#### Scenario: Another account
- **WHEN** the user signs out and another person signs in
- **THEN** the number of the first account does not appear
