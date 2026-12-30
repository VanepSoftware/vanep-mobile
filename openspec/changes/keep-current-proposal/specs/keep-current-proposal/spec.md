## ADDED Requirements

### Requirement: Keep the current version

The driver SHALL be able to answer a pending adjustment by keeping the current
version as it is, after confirming.

#### Scenario: Keep

- **WHEN** the driver taps "Manter atual" and confirms with "Manter proposta"
- **THEN** the app records the answer once, even on repeated taps
- **AND** sends the optional message to the chat and shows "Proposta mantida. A família foi avisada."

#### Scenario: Refused

- **WHEN** the answer cannot be recorded
- **THEN** the app shows the failure and sends no message

### Requirement: Kept versions in the chat and the history

The chat SHALL show a card for each keep, and the history one entry.

#### Scenario: Two adjustments answered at once

- **WHEN** one keep answered two adjustments
- **THEN** the history shows a single "Versão N mantida pelo motorista" entry

#### Scenario: Answered adjustment

- **WHEN** an adjustment was answered by a keep or by a new version
- **THEN** its card shows "Respondido" and offers no action

### Requirement: The family learns about the keep

The family home and the `PROPOSAL_KEPT` push SHALL lead to the kept proposal.

#### Scenario: Push

- **WHEN** the family taps a `PROPOSAL_KEPT` notification
- **THEN** the app opens that proposal, or the proposals list if it cannot be read
