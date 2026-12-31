# Dependents under contract (VAN-164)

## Why

While a dependent has a contract in progress, the API refuses to remove them or
to change their school, address or school days. The app only finds out on save,
after the family has already filled everything in.

## What changes

- Removing a dependent under contract explains why it is not possible and leads
  to the contract.
- School, school days and pickup open for reading: the save button is gray with
  a lock, and trying to change something explains that the contract has to change.
- "Solicitar alteração" opens the coming soon page.

## Out of scope

- The change request itself (VAN-36).
- Personal data, which the API accepts under contract.
- Reference address and map (VAN-168).

## Dependency graph

    core/ui (locked button, contract drawings)
      └── dependents/presentation (notice, locked editors, removal)

## PR plan

| PR | Contents | Depends on | Parallel with |
| --- | --- | --- | --- |
| 1 | Locked pieces, notice, removal and the three editors | VAN-163 | — |

Only the presentation layer changes, so it fits in a single PR.
