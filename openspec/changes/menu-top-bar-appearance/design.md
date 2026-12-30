## Context

- `buildProfileMenu` gives the sections of the menu for each role, and
  `AccountDrawer` draws them. Entries have an `enabled` flag only because of the
  two that open nothing.
- `VanepHomeTopBar` is the same widget in the three homes. It lives in
  `lib/core/ui`, so it cannot read a module.
- `NotificationsCubit` only knows the pages it loaded and only lives while the
  notifications page is open, so it cannot give the number on the bell.
- The API answers `{ "count": n }` in `GET /api/notifications/unread-count`.
- `VanepLogo` at 69 px wide is 18 px high, the size of the canvas.

## Decisions

### D1. An entry in the menu always opens something

`ProfileMenuEntry` and its `enabled` flag are removed; a section is a list of
`ProfileMenuId`. `paymentMethods` and `privacySecurity` leave the enum with their
labels and icons, so a greyed-out entry cannot come back by accident.

| Role | Conta | Serviços | App | Untitled |
| --- | --- | --- | --- | --- |
| Family | Dados pessoais | — | Aparência | Sair |
| Driver | Dados pessoais, Dados profissionais | — | Aparência | Sair |
| Assistant | Dados pessoais | Minhas vans | Aparência | Sair |

Icons keep the outlined style of the app: `dark_mode_outlined` for Aparência and
`badge_outlined` for Dados profissionais.

### D2. The version sits at the foot of the drawer

The version widget moves from the settings page to `lib/core/ui`, since `auth`
cannot import `settings`. It stays below the list, outside the scroll, so it is
visible without scrolling.

It keeps the build number, as the settings page has today: "Versão 1.4.0 (build
29)". Two test builds can have the same version, and the build tells which one
the tester has. The canvas shows only the version.

### D3. The rating follows the language

`NumberFormat('0.0', l10n.localeName)`, as the proposals and the driver profile
already do: 4,9 in Portuguese and 4.9 in English.

### D4. One small cubit holds the unread number

`UnreadNotificationsCubit` holds an integer, starts at 0 and is provided with the
other cubits of each shell, so it ends with the session. It reads the number:

- when the shell opens;
- when the app comes back to the foreground;
- when the user leaves the notifications page;
- when a negotiation changes, through the existing `withAutoRefresh` (family and
  driver).

A failed read keeps the last number and shows no message: the bell is not the
place to report a network error. When two reads overlap, only the last one
counts.

The shells pass the number down to `VanepHomeTopBar`.

Discarded: counting the unread items of the loaded pages. It is wrong as soon as
there is a second page.

### D5. The badge

| Unread | Badge | Announced as |
| --- | --- | --- |
| 0 | none | "Notificações" |
| 1 to 99 | the number | "Notificações, 3 não lidas" |
| 100 or more | "99+" | "Notificações, mais de 99 não lidas" |

White text on a red from the palette, never a literal color. Contrast with white:

| Token | Light | Dark |
| --- | --- | --- |
| `danger` | 4.40 | 2.92 |
| `dangerText` | 5.52 | 2.26 |

Both dark values are below 4.5, so the badge uses `VanepPalette.light.dangerText`
in the two themes. It is also the red of the canvas.

The badge has a fixed height, so its text does not grow with the system font; the
number is still announced in full by the screen reader.

### D6. The logo is centered on the screen

Both buttons have the same width, so the logo stays in the middle with or without
a badge. It uses `textPrimary`, to be readable in both themes, and is not a
button.

## Risks

- **R1. The number can be late.** A notification that is not about a negotiation,
  received with the app open, only counts on the next read. The same happens when
  the user leaves the notifications page before the API records the last read.
- **R2. Text conflicts.** #236, #257, #258 and #319 also change the ARB files.
- **R3. The foot of the menu differs from the canvas.** It keeps the build number
  on purpose (D2), and the description of PR 2 says so.

## Phased delivery

```
staging ─ spec ─ PR 2 (menu and Appearance) ─ PR 3 (top bar)
```

| PR | Contents | Depends on | Parallel with |
| --- | --- | --- | --- |
| 1 | This spec | — | — |
| 2 | Menu and Appearance page | 1 | — |
| 3 | Logo and unread number | 2 (branch order only) | — |

PR 3 has the data and the screen of the number together, to keep the stack at
three PRs.
