## Why

Every screen that shows a student repeats school, pickup, days, legs and times in its own layout, and each screen drifts from the others. The design study "Padrão do aluno" sets one pattern: a screen shows the student as a row (avatar and full name, with the age only for the driver), and the row opens one student detail screen with the same order in every context. The API change `student-detail-pattern` (vanep-api-java) adds the data the detail needs.

## What Changes

- New shared student detail screen and student rows in `lib/core/ui/`: header (name, age for the driver), School (name and address), Pickup (address, optional wait at the stop and note), Days and legs (one row per weekday with the shift and Ida/Volta, each leg with its time of that day).
- New fields read from the API, all optional so the app keeps working before the API ships:
  - request item (driver): `schoolAddress`;
  - proposal item: `schoolName`, `schoolAddress`, `pickupNeighborhood`, `pickupCityName`, `pickupStateUf`, `pickupAddress` (client), `dependentAge` (driver);
  - proposal and contract: `driverWaitToleranceMinutes`;
  - contract item: `schoolAddress`, `dependentAge`, `pickupStateUf`.
- Proposal (client, D1): students become rows; days, legs and the time of each leg move to the detail.
- Contract (client D2, driver D5): student cards become rows; the detail shows the time of each leg per day and the wait at the stop.
- My van: students show only the full name and open the contract detail (D2).
- Dependents list: only the full name and the incomplete warning. Dependent detail (D3): the van row gets a green check when there is a van, and the contract row shows "Em vigor até dd/mm/aaaa".
- Quote request (client, R2): students are checkbox rows; a selected student opens the request detail (R2a) to edit the legs; an incomplete student shows "Cadastro incompleto" and a chevron that opens the completion flow.
- Client request without a proposal (open, closed, cancelled; R9 and R10): students show the full name and the school, without chevron; the start date has its own section; days and legs leave the screen.
- Driver request (D4) and driver proposal: students become rows with the first name and age; route and days leave the screen.
- Driver request screen (A5): the client's first name in the app bar caption, with the chat as an app bar icon; a top card with "Pedido novo · Expira em N dias" and the client's initial and first name; an "Início" section with "A partir de"; one "Ocupação · <turno>" section per van and shift with the model, plate, occupancy and a bar that adds the seats of the request; the family message in quotes; "Recusar pedido" at the end of the body and only "Montar proposta" in the footer.
- Driver adjustment: the student row comes before the current version, which no longer lists days and pickup.
- Days and legs: after the request is sent, a leg not taken shows a dash instead of a muted chip.
- Contract detail: the status card shows a tinted circle with an icon by status; the signed PDF row has no subtitle.

## Capabilities

### New Capabilities
- `student-detail`: how screens list students and what the student detail shows in each context.

### Modified Capabilities
None.

## Impact

- Modules: `client_proposals`, `driver_proposals`, `negotiations`, `contracts`, `client_vans`, `dependents`; shared code in `lib/core/`.
- Removes the per-student contract cards and the contract schedule table.
- Out of scope: the assistant student detail (D6), the contract renewal screen (A7, not in the app yet), the legs locked by an active contract in R2a (contract activation), per-student value.
