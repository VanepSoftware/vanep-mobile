# Notifications: open the right item and the new screen (VAN-142, VAN-162)

## Why

- Tapping a push or a notification mostly opens a list. Only the family's
  proposal and the chat open the item itself; every negotiation push of the
  driver lands on the Propostas tab.
- The API is about to send more of them (VAN-38: new request, requested
  adjustment, declined request, withdrawn proposal, deadline about to end).
- The notifications page is one long list with full dates and an hourglass for
  the empty state. The canvas (Globais, board Notificações, 5a to 5e) groups it
  by day, with an icon per subject and short lines.

## What changes

- **Tap (VAN-142):** a notification about a service request, a proposal or a
  contract opens that negotiation or contract, for the family and the driver,
  from the push and from the list.
- **Screen (VAN-162):** groups by day in cards, icon per subject, short time,
  unread dot on the right, "mark all as read" as an icon in the app bar, and the
  shared empty, loading and could-not-load states.
- The new API types need no app release: they already navigate by `deeplink`,
  and their icon comes from the type's prefix.

## Out of scope

- The rest of VAN-142: family invite with the code filled in, assistant invite,
  assistant links, driver registration and documents links. They have nothing
  to do with the negotiation and stay in that task.
- Push on iOS: Firebase is only configured on Android.
- An unread counter on the home bell. The canvas does not have it.
- The texts: title and body come from the API (VAN-38).
- The other screens of VAN-160.

## Capabilities

### New Capabilities

- `notification-navigation`: what each notification opens for each role.
- `notifications-screen`: the notifications page.

## Impact

- `lib/app.dart`, `client_shell`, `driver_shell`, module `notifications`,
  `app_pt.arb` and `app_en.arb`.
- No API change, no new dependency, no feature flag: both replace screens that
  already exist.
