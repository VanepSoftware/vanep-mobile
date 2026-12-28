| PR | Contents | Depends on | Parallel with |
|---|---|---|---|
| 1 | Shared visual base, contracts and signature | — | 2 |
| 2 | Negotiation data for the new API, client proposals | 1 (visual base) | 3 |
| 3 | Driver proposals, conversation cards, dark theme review | 2 (negotiation data) | — |

## Phase 1: contracts and signature (branch `feat/VAN-158-1-contracts`)

- [x] 1.1 Drawings, hero card, deadline card, linked timeline, closed card, empty and error states
- [ ] 1.2 Contract data: vehicle year, client's phone
- [ ] 1.3 Contract page for every state, both sides
- [ ] 1.4 Refusal, review and PDF states
- [ ] 1.5 Lists, groups and search by student
- [ ] 1.6 `make lint` and `make test`

## Phase 2: client proposals (branch `feat/VAN-158-2-client-proposals`)

- [ ] 2.1 Negotiation data: decline reasons, `openedAt`, `pendingAdjustments`, adjustment suggestions
- [ ] 2.2 Quote request
- [ ] 2.3 List and request page
- [ ] 2.4 Proposal page and versions sheet
- [ ] 2.5 Adjustment by type
- [ ] 2.6 Accept, decline and accepted page
- [ ] 2.7 `make lint` and `make test`

## Phase 3: driver proposals (branch `feat/VAN-158-3-driver-proposals`)

- [ ] 3.1 List, "Novo" and closed page
- [ ] 3.2 Request page and decline
- [ ] 3.3 Composer in four steps with the local draft
- [ ] 3.4 Sent page
- [ ] 3.5 Proposal page, adjustment by type and ending the negotiation
- [ ] 3.6 Conversation cards
- [ ] 3.7 Dark theme review of every new screen
- [ ] 3.8 `make lint` and `make test`
- [ ] 3.9 Manual test on the simulator, both sides
