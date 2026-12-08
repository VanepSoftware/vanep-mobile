# Keep the current proposal (VAN-127, item 2)

## Why

"Manter atual" only opened the chat: the adjustment stayed pending for both
sides and nothing recorded the driver's answer.

## What changes

- "Manter atual" calls `POST /api/drivers/me/proposals/{token}/keep`, then
  reloads; the adjustment screen closes and a confirmation shows.
- Adjustments carry `answeredAt`; the history shows "Versão N mantida pelo
  motorista" once per keep.
- The notice says keeping answers the request without changing the proposal,
  and that the validity stays the same.
- The family side needs no change: the request summary stops flagging the
  adjustment, so the proposal is back on their turn.

## Out of scope

- Renewing the validity on keep (decided: it does not renew).
- Limiting the number of adjustment requests (decided: no limit).
- Opening the proposal from a push notification.
