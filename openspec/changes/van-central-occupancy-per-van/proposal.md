# Van central: occupancy of each van (VAN-127, item 5)

## Why

With more than one van, the van central shows no occupancy at all, only that the
driver total cannot be attributed to the selected van. The API already answers
per van (`GET /api/drivers/me/occupancy?vehicleToken=`), used by the proposal
seats since VAN-116.

## What changes

- With several vans, the central loads the occupancy of each one and shows the
  selected van's shifts on its card.
- A van whose occupancy cannot be loaded shows the generic unavailable message;
  the others are unaffected.
- The students entry of the menu summarizes the selected van, like the list it
  opens.
- The "cannot be attributed to this van" copy is removed.
- The service section is titled "Atendimento geral": its switch and its areas
  apply to every van. Its items show no summary, so the switch no longer
  reads the selected van's seats as if they were the driver's.
- The occupancy of each van is fetched as soon as the vans are known, alongside
  the other calls.

## Out of scope

- Occupancy on a future date and any API change (other VAN-127 items).
- Filtering the students list by van.
