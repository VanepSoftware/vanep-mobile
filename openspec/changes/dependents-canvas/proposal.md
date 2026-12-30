# Dependents screens as the canvas (VAN-163)

## Why

The dependents list, detail and editors drifted from the "Vanep — Telas Mobile"
canvas. Two gaps also mislead the family: a dependent without a van shows a
contract row that leads nowhere, and personal data can be sent again while a
field still shows an error.

## What changes

- The incomplete profile card shows its steps on a track: done, next and pending.
- A dependent without a van reads "Sem van", and the row does not open anything.
  The contract row shows only with a van.
- Failed loads of the list and of the school days use the shared failed view.
- The school days row of the detail retries from the whole row.
- Personal data cannot be saved while a field has an error.
- Icons, skeletons and the profile address card follow the canvas.

## Out of scope

- The "Hoje" block of the detail.
- Screens of a dependent under contract (VAN-164).
- Reference address and map (VAN-168).
