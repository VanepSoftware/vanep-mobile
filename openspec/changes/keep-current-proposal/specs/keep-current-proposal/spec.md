## ADDED Requirements

### Requirement: Keep the current version

The driver SHALL be able to answer a pending adjustment by keeping the current
version as it is.

#### Scenario: Keep

- **WHEN** the driver taps "Manter atual" on a pending adjustment
- **THEN** the app records the answer and shows "Proposta mantida. A família foi avisada."
- **AND** the proposal leaves the adjustment screen

#### Scenario: Refused

- **WHEN** the answer cannot be recorded
- **THEN** the app shows the failure and keeps the adjustment on screen

### Requirement: Kept versions in the history

The negotiation history SHALL show one entry each time the driver kept a version.

#### Scenario: Two adjustments answered at once

- **WHEN** one keep answered two adjustments
- **THEN** the history shows a single "Versão N mantida pelo motorista" entry
