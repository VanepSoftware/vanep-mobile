# Account menu, top bar and Appearance page as in the canvas (VAN-161)

## Why

- The account menu shows entries that open nothing: "Formas de pagamento" and
  "Privacidade e segurança" are greyed out. In the canvas the menu only shows
  what opens.
- The top bar of the home has neither the logo nor the number of unread
  notifications.
- The settings page only has the theme, under a title that says something else.

Canvas: page Globais, board Menus e barras (4a to 4d, 4f) and board Conta
(6j, 6k).

## What changes

- **Menu (4a to 4d):** the greyed-out entries leave, "Preferências" becomes
  "App", "Configurações" becomes "Aparência" with a moon icon, and the app
  version goes to the foot of the menu. For the driver, "Dados profissionais"
  gets a badge icon and the rating uses the comma of the language (4,9).
- **Appearance (6j, 6k):** the page is titled "Aparência" and loses the repeated
  subtitle and the version line.
- **Top bar (4f):** the logo in the middle and the number of unread
  notifications on the bell, for the three roles.

The number on the bell closes an item that `notifications-open-and-redesign`
(#313) left out of scope with the note that the canvas did not have it. Screen
4f, "Topo, com avisos novos", does.

## Out of scope

- "Privacidade" (6l, VAN-173) and "Ajuda" (6q to 6t, VAN-174). Their screens do
  not exist yet; each entry arrives with its screen.
- The bottom bar and "Minhas vans", which already match the canvas.
- The rating with a dot on the driver card of the search (`driver_card.dart`).

## Differences from the canvas

To repeat in the description of the PR that delivers each one:

- "Privacidade" and "Ajuda" are not in the menu (PR 2).
- The badge has the same red in the light and dark themes (PR 3, D5).
- Above 99 the badge shows "99+", which the canvas does not define (PR 3).

## Open questions

- **Keep the build number while the app is in testing?** The canvas shows
  "Versão 1.4.0"; today the app shows "Versão 1.4.0 (build 29)", and testers use
  the build to report problems. This change follows the canvas until Jão
  answers.

## Capabilities

### New Capabilities

- `account-menu`: entries, header and foot of the menu for each role.
- `home-top-bar`: logo and unread number of the home top bar.
- `appearance-page`: the page that replaces Settings. It supersedes the
  "Settings page exposes the choice" requirement of `dark-theme`; the choice
  itself does not change.

## Impact

- Modules `auth`, `settings` and `notifications`, `lib/shell`, `lib/core/ui`,
  `app.dart`, `environment.dart`, `app_pt.arb` and `app_en.arb`.
- No API change: `GET /api/notifications/unread-count` already exists.
- No new dependency and no feature flag: it changes screens that already exist.
