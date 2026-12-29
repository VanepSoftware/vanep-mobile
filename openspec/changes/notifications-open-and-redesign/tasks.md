> Genwork: **VAN-142** (phase 1, only the negotiation part) and **VAN-162** (phase 2).
> The graph is at the end of `design.md`.

## Phase 1 (branch name: [feat/VAN-142-notification-tap])

- [x] 1.1 Tests of `client_shell` and `driver_shell` for each row of D1, and of the last tap (D3)
- [x] 1.2 Tests of the proposal lookup: found, not found, no connection (D2)
- [x] 1.3 Route of the proposal detail by request token, reused by the existing callers
- [x] 1.4 Family: request, proposal and contract open the item
- [x] 1.5 Driver: request, proposal and contract open the item
- [x] 1.6 Run `make lint` and `make test`
- [x] 1.7 Code review, check on the simulator and open PR

## Phase 2 (branch name: [feat/VAN-162-notifications-screen])

- [ ] 2.1 Tests of `notificationSubjectOf`, of the groups and of the time (D4, D5)
- [ ] 2.2 `NotificationSubject`, groups and time formatter
- [ ] 2.3 Page tests: groups, row read and unread, mark all, each state, dark theme, 320 px at 200%
- [ ] 2.4 Row, group card and app bar icon (D6, D7)
- [ ] 2.5 Empty, loading and could-not-load states (D7)
- [ ] 2.6 Remove the ARB keys and code left unused
- [ ] 2.7 Run `make lint` and `make test`
- [ ] 2.8 Code review, compare with the canvas on the simulator and open PR

## After the merge

- [ ] Canvas: label of 5a to 5e and the pink post-it
- [ ] VAN-142: keep the invites, assistant and driver registration links in the task
