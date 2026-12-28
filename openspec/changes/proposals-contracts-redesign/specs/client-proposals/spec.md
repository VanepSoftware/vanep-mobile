## ADDED Requirements

### Requirement: Quote request (r-1-*)
The client SHALL choose who goes, see the days and legs of each student, choose the start date and write a message. A student whose legs are all under contract SHALL be shown as such and SHALL NOT be selectable. Missing data, the limit of five requests, a driver without seats and a negotiation already open SHALL each have their own state with the action that solves it.

#### Scenario: Negotiation already open (r-1-12)
- **WHEN** there is an open request with the same driver
- **THEN** the page offers to open it and does not send another

### Requirement: Request page (r-3-*)
A request without a proposal SHALL show its state, the next steps and what was asked. A declined one SHALL show the reason and the message of the driver.

#### Scenario: Declined by the driver (r-3-5)
- **WHEN** the driver declined with "Não tenho vaga" and a message
- **THEN** both are on the page

### Requirement: Proposal page (r-4-*)
The proposal SHALL show the driver, the monthly price with the installments, the change since the previous version, the deadline, the driver's message, the conditions and the students. It SHALL NOT show the van. The comparison between versions SHALL open as a sheet.

#### Scenario: New version (r-4-2)
- **WHEN** version 2 costs R$ 300 and version 1 cost R$ 340
- **THEN** the price shows R$ 40 less and "Comparar" opens the sheet with both versions

#### Scenario: Old version (r-4-8)
- **WHEN** the client opens version 1 while version 2 is current
- **THEN** the page says it is an old version and has no accept, adjust or decline

#### Scenario: Expired proposal while the driver can still answer (r-4-9, r-5-9)
- **WHEN** the proposal is past its validity and the request is open again, or the API has not expired the proposal yet
- **THEN** the page and the notice say the driver can already send another, offer to look for another driver and to chat, and do not offer a new request

#### Scenario: Expired proposal of a closed request (r-4-9)
- **WHEN** the request expired too
- **THEN** the page offers "Pedir nova proposta"

#### Scenario: Closed request opened from the list (r-4-10)
- **WHEN** the client opens a closed request that had proposals
- **THEN** the page shows the last proposal; one declined with a reason reads as declined, and one closed by cancelling the request reads as cancelled

### Requirement: Adjustment by type (r-5-1 to r-5-2d)
The client SHALL choose what to change and fill the new value: price, installments, days and times per student, or period. The message SHALL be optional, except for "Outro", where it is required and there is nothing to fill. Sending SHALL stay disabled while the suggestion is equal to the current proposal.

#### Scenario: Days of one of two students
- **WHEN** the client changes Wednesday for one student only
- **THEN** only that student is sent, with the whole new week

### Requirement: Decline with a reason (r-5-3, r-5-4)
Declining SHALL ask for one of the reasons of the API and accept a message.

#### Scenario: Price
- **WHEN** the client picks "Valor acima do esperado" and writes a message
- **THEN** the app sends `PRICE_TOO_HIGH` with the message

### Requirement: Accept (r-5-5 to r-6-4)
Accepting SHALL keep the consent for the children's data. Each refusal of the API SHALL have its own notice with the action that solves it. The accepted page SHALL follow the contract being generated until it is ready.

#### Scenario: Contract ready (r-6-3)
- **WHEN** the contract finishes generating while the page is open
- **THEN** the page offers to see and sign it
