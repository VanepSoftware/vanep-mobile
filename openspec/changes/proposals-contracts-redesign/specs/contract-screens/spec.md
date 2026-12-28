## ADDED Requirements

### Requirement: Contract page by state
The contract page SHALL show, for both parties, in this order: the state (drawing, title and text), the signature deadline when there is one, the signatures timeline, the contract summary in one card and the actions of the state. It SHALL cover preparing, taking long, document problem, ready to sign, few hours left, waiting for the other party, confirming, finishing, deadline over, blocked, cancelled, signed, starts today, in force, suspended, terminated, ended and read-only.

#### Scenario: Client's turn to sign (r-7-2)
- **WHEN** the client opens a contract waiting for their signature
- **THEN** the page shows "Sua vez de assinar", the deadline, the timeline, the summary, "Recusar contrato" at the end of the page and "Revisar e assinar" in the footer

#### Scenario: Few hours left (r-7-3, m-6-4)
- **WHEN** less than 12 hours are left
- **THEN** the deadline card is red

#### Scenario: Cancelled (r-9-*, m-8-*)
- **WHEN** the contract was cancelled
- **THEN** one red card shows the reason in neutral words and "Este contrato não tem validade."
- **AND** a contract that had been signed still opens its signed PDF

#### Scenario: Refused by the driver (r-9-1)
- **WHEN** the client opens a contract the driver refused and its students still have proposals to answer
- **THEN** the page lists them between the actions and the summary, and a tap opens the proposal
- **AND** nothing is shown when there is none

#### Scenario: Loading (r-6-8)
- **WHEN** the contract is loading
- **THEN** the page shows the grey shape of its cards

#### Scenario: In force (r-10-3, m-9-2)
- **WHEN** the contract is in force
- **THEN** the page shows the other party, the van with year and plate, the monthly amount with the due day, the shortcuts and the students, and no payment status

### Requirement: Coming soon actions
"Ver parcelas", "Pedir alteração", "Cancelar contrato" of a signed contract and "Falar com o suporte" SHALL open the coming soon page.

#### Scenario: Support
- **WHEN** the client taps "Falar com o suporte" on a blocked contract
- **THEN** the coming soon page opens

### Requirement: Client's phone
The driver SHALL be able to call the client from a contract signed by both. The action SHALL NOT appear without a phone.

#### Scenario: Before both signatures
- **WHEN** the API sends no phone
- **THEN** the call action is not on the page
