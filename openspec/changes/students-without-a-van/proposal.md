# Students without a van (VAN-127, situation 6)

## Why

Some students of a driver have no van: unlinked passengers registered without
one, contracts created by an admin before vans were recorded, and students of a
van that was deleted. They count in every van's seats and show up in every
van's student list. The API now fixes the ones it can (a driver with a single
van) and lets the driver choose the van of the rest
(`PUT /api/drivers/me/students/{token}/vehicle`).

## What changes

- The van's student list shows a "Sem van" card on top with the students that
  have no van, instead of mixing them into the list.
- Each one has "Colocar nesta van". A confirmation comes first; for a contract
  student it says the van applies to the whole contract and cannot be changed
  later.
- After choosing, the list reloads and the student moves into the van.

## Out of scope

- Moving a student that already has a van to another van.
- Deleting a van from the app.
