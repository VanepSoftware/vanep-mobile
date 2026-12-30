# Keep the current proposal (VAN-127, item 2)

## Why

"Manter atual" only opened the chat: the adjustment stayed pending for both
sides and nothing recorded the driver's answer.

## What changes

- "Manter atual" (proposal screen and chat adjustment card) opens a
  confirmation sheet with value, validity and an optional message (300
  characters), then calls `POST /api/drivers/me/proposals/{token}/keep`. The
  message goes to the chat as a normal message after the keep.
- Keeping gives the family at least 24 hours to answer; the sheet says so when
  less than that is left.
- The chat shows a card for each keep. The family's "Ver proposta" and
  "Aceitar" move from the version card to the latest kept card.
- Answered adjustment cards show "Respondido" and lose their buttons.
- The family home says "Proposta mantida" when the request summary has `keptAt`.
- A `PROPOSAL_KEPT` push opens that proposal.
- Adjustments carry `answeredAt`; the history shows "Versão N mantida pelo
  motorista" once per keep.

## Out of scope

- Limiting the number of adjustment requests (decided: no limit).
- Opening the proposal from other push notifications.
