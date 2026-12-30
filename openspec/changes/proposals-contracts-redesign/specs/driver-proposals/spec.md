## ADDED Requirements

### Requirement: Negotiation list (m-1-*)
The list SHALL separate what waits for the driver from what waits for the family, and closed ones SHALL be on their own page. A request the driver never opened SHALL be marked "Novo". A pending adjustment SHALL say what changes.

#### Scenario: Adjustment of price (m-1-2)
- **WHEN** the family asked for R$ 300 on a proposal of R$ 340
- **THEN** the row shows "Ajuste pedido: de R$ 340 para R$ 300"

### Requirement: Request page (m-2-*)
The request SHALL start with the van, its seats by shift and whether they are enough, followed by the students and the request. The driver SHALL be able to switch the van. Declining SHALL ask for a reason and accept a message, both visible to the family.

#### Scenario: Not enough seats (m-2-3)
- **WHEN** the van has fewer free seats than students in a shift
- **THEN** the page says so and does not block the proposal

### Requirement: Proposal in four steps (m-3-*)
A proposal SHALL be built in Valores, Dias e horários, Condições and Revisar. Each step SHALL block the next while incomplete. "Alterar" in the review SHALL open that step and return to the review. Leaving SHALL keep the draft on the device until it is sent.

#### Scenario: Coming back (m-3-2)
- **WHEN** the driver leaves on step 2 and opens the same request later
- **THEN** the draft is as it was left

#### Scenario: Different time on one day (m-3-4)
- **WHEN** the driver changes the time of Friday only
- **THEN** the other days keep the common time and Friday is shown apart

#### Scenario: Van changed (m-3-16)
- **WHEN** the van of the last proposal cannot be used because of a document
- **THEN** the draft moves to one that can and the page says why

### Requirement: Sent (m-3-8)
After sending, a page SHALL show what happens next and lead back to the negotiations.

#### Scenario: Sent
- **WHEN** the proposal is sent
- **THEN** the page shows the steps with the family's deadline and the local draft is gone

### Requirement: Answer an adjustment (m-4-3*)
The driver SHALL see the current value beside the one asked for, by type, with the message of the family, and SHALL be able to accept, propose something else or keep the proposal. With "Outro" there is nothing to accept.

#### Scenario: Only a message (m-4-3d)
- **WHEN** the family asked for "Outro"
- **THEN** the page has no footer and "Mudar proposta" is the first shortcut

#### Scenario: Accept (m-4-3e)
- **WHEN** the driver accepts R$ 300
- **THEN** the app sends a new version equal to the current one with that price
- **AND** the adjustment is no longer pending

#### Scenario: Two adjustments pending
- **WHEN** the family asked for a new price and then for a new period
- **THEN** both are on the page and accepting applies both

### Requirement: End the negotiation (m-4-6)
Ending SHALL be at the end of the page, outside the footer, and SHALL ask for a reason and accept a message.

#### Scenario: Cannot meet the price
- **WHEN** the driver picks "Não consigo fazer esse valor"
- **THEN** the app sends `CANNOT_MEET_PRICE`
