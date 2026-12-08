## ADDED Requirements

### Requirement: Seats on the start date

The request seats and the proposal composer SHALL count the seats held on the
start date of the negotiation.

#### Scenario: Request without a proposal

- **WHEN** the driver opens a request
- **THEN** the seats are those held on the date the family asked to start

#### Scenario: Request with a proposal

- **WHEN** the request already has a current proposal
- **THEN** the seats are those held on the proposal's start date

#### Scenario: Composer

- **WHEN** the driver opens the composer
- **THEN** each van's seats are those held on the same start date
