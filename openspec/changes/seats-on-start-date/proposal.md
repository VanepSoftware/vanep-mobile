# Proposal seats on the start date (VAN-127, item 1)

## Why

The seats shown on a request and in the proposal composer count today's active
contracts. A contract that starts later, or an accepted proposal still waiting
for the signatures, does not hold a seat, so the same last seat can be offered
to more than one family.

## What changes

- The occupancy call takes an optional day (`GET /api/drivers/me/occupancy?date=`).
- The request seats and the composer ask for the seats held on the start date:
  the current proposal's start, else the date the family asked for.
- The composer counts them on the start date of its own form, and reloads them
  when the driver changes it.
- The composer shows capacity and seats in one strip inside the van select.
- The notice under the seats says they are counted on the start date, including
  contracts awaiting signatures.

## Out of scope

- The van central, which keeps today's occupancy.
- Refusing an acceptance when the van is full.
