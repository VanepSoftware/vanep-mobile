> Genwork: **VAN-161**. The graph is at the end of `design.md`.

## Phase 1 (branch name: [chore/VAN-161-menu-top-bar-spec])

- [x] 1.1 Proposal, design, specs and tasks
- [ ] 1.2 Open PR

## Phase 2 (branch name: [feat/VAN-161-menu-appearance])

- [ ] 2.1 Tests of `buildProfileMenu` for each role, and of the drawer: entries, icons, rating and version
- [ ] 2.2 Menu without the greyed-out entries and the `enabled` flag (D1)
- [ ] 2.3 Version at the foot of the drawer (D2)
- [ ] 2.4 Rating in the format of the language (D3)
- [ ] 2.5 Page titled "Aparência", without subtitle and version, with its tests
- [ ] 2.6 Remove the ARB keys and code left unused
- [ ] 2.7 Run `make lint` and `make test`
- [ ] 2.8 Code review, compare with 4a to 4d, 6j and 6k in both themes, and open PR with the evidence

## Phase 3 (branch name: [feat/VAN-161-top-bar])

- [ ] 3.1 Tests of the unread number: read, failure, overlapping reads (D4)
- [ ] 3.2 Endpoint, repository, use case and `UnreadNotificationsCubit`
- [ ] 3.3 Tests of the top bar: logo, 0, 1, 99 and 100 unread, screen reader, dark theme, 320 px at 200%
- [ ] 3.4 Logo and badge in `VanepHomeTopBar` (D5, D6)
- [ ] 3.5 The three shells show the number and read it again as in D4, with their tests
- [ ] 3.6 Run `make lint` and `make test`
- [ ] 3.7 Code review, compare with 4f for the three roles in both themes, and open PR with the evidence

## Before the last merge

- [ ] Jão's answer about the build number (open question in `proposal.md`)
- [ ] Every difference from the canvas is in the description of its PR

## After the merge

- [ ] Canvas: label of 4a to 4d, 4f, 6j and 6k, and the pink post-it
