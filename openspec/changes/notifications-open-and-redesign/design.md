## Context

- `DeeplinkTargetResolver` already turns a push, a notification of the list and
  an App Link into one `PushNavigationTarget`, with the token of the item. The
  shells decide what to open in `openPushTarget`.
- The item screens exist and load by token: `ProposalDetailPage` (family,
  request token), `DriverNegotiationPage` (request token) and
  `ContractDetailPage` (contract token, both sides through `ContractViewer`).
- Both negotiation screens close themselves with
  `negotiationFailureNotFound` when the API answers 404, and offer a retry when
  the load fails. The contract screen has its own unavailable state.
- A proposal link only has the proposal token. `Proposal.serviceRequestToken`
  gives the request.

## Decisions

### D1. The item screen opens at once and owns its failures

A request or contract link pushes the screen with the token of the link. The
screen shows its skeleton, its retry and its "not available" message, as it does
from the lists. No lookup before opening, so a slow network never looks like a
dead tap.

| Target | Family | Driver |
| --- | --- | --- |
| `ServiceRequestPushTarget` | proposal detail by request token | driver negotiation by request token |
| `ProposalPushTarget` with token | lookup, then proposal detail | lookup, then driver negotiation |
| `ProposalPushTarget` without token | proposals list | Propostas tab |
| `ContractPushTarget` with token | contract, client viewer | contract, driver viewer |
| `ContractPushTarget` without token | Vans tab | Propostas tab |
| others | unchanged | unchanged |

Discarded: looking every item up before opening. It doubles the calls and hides
the loading.

### D2. A proposal link is resolved to its request

The proposal is read by its token and the negotiation opens by
`serviceRequestToken`. It shows the current state of the negotiation, not the
version of the link: after a withdrawal the family sees that the request is
waiting again; after a new version, the new one.

When the proposal cannot be read, the user stays on the shell with a message:
`negotiationFailureMessage` of the failure. Today the family falls into the list
with no explanation.

### D3. The last tap wins

The lookup of D2 is asynchronous. A target opened while an earlier one is still
being looked up replaces it: the earlier result is dropped, so two taps never
stack two screens. The same holds when the user leaves the shell (sign-out).

### D4. One function gives the subject, by prefix

`notificationSubjectOf(type)` in the domain of `notifications` maps the API type
to a `NotificationSubject`. The icon derives from it in presentation.

| Type | Subject | Icon (canvas) |
| --- | --- | --- |
| `CHAT_MESSAGE` | chat | `chat_bubble` |
| `CONTRACT_STARTED` | transport | `airport_shuttle` |
| `CONTRACT_*` | contract | `contract` |
| `PROPOSAL_*`, `SERVICE_REQUEST_*` | negotiation | `request_quote` |
| `DRIVER_*` | account | `verified_user` |
| anything else | other | `notifications` |

By prefix, so the types of VAN-38 and the next ones get the right icon without a
release. The deadline types use the icon of their own subject. Flutter's `Icons`
has no `contract`: use `Icons.description_outlined`.

### D5. Groups and time

Groups come from the calendar day in local time, in one pure function that
receives `now`:

| Group | Days ago | Time shown |
| --- | --- | --- |
| Hoje | 0 | `9:12` |
| Ontem | 1 | `17:05` |
| Esta semana | 2 to 6 | `ter.` |
| Mais antigas | 7 or more | `27/12`, or `27/12/25` in another year |

- "Esta semana" is the last seven days, not the calendar week, so each weekday
  appears once and is not ambiguous.
- "Mais antigas" is not in the canvas; it was decided on 2026-12-29.
- A date in the future (device clock behind) counts as today.
- The groups derive from the cubit's list on each build. The cubit keeps the flat
  list and its paging.

### D6. The row

| Element | Unread | Read |
| --- | --- | --- |
| Icon bubble, 40 | blue on light blue | grey on light grey |
| Title, 15 | weight 700 | weight 600 |
| Body, 13 | secondary text | same |
| Time, 12, right | secondary text | same |
| Dot, 8, right of the time | action color | absent |

The body takes up to two lines. The canvas shows one, and the API's short texts
fit in one; the second line keeps the older long texts, and a deadline at the
end of the line under a large font, from being cut.

The dot is announced as "Não lida". The whole row is one button.

### D7. States

- Mark all as read: `done_all` icon in the app bar, with the current label as
  tooltip, only while there is something unread.
- Empty: bell icon and one sentence, centered. `VanepComingSoon` leaves this
  page.
- Could not load: `VanepLoadFailedView`. Loading: `VanepSkeleton` in the shape
  of the groups.
- Pull to refresh works in the list and in the empty state.

## Risks

- **R1. VAN-160 redesigns the shared empty state.** This change adds only what the
  notifications page needs in `lib/core/ui`; VAN-160 extends it.
- **R2. VAN-65 creates proposals without a service request.** Whoever lands last
  handles a renewal proposal in D2.
- **R3. Long texts until VAN-38 reaches production.** Two lines and an ellipsis;
  the tap opens the item.

## Phased delivery

```
staging ─ spec ─ PR 1 (tap) ─ PR 2 (screen)
```

| PR | Contents | Depends on | Parallel with |
| --- | --- | --- | --- |
| 1 | What each notification opens | spec | — |
| 2 | Notifications screen | 1 (branch order only) | — |
