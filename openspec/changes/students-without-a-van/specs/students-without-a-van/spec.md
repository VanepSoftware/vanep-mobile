## ADDED Requirements

### Requirement: Students without a van are set apart

The van's student list SHALL show the students without a van in a separate
"Sem van" card above the list, and leave them out of the list itself.

#### Scenario: A student without a van

- **WHEN** the list has a student whose van is empty
- **THEN** the student appears only in the "Sem van" card

#### Scenario: Every student has a van

- **WHEN** no student lacks a van
- **THEN** the card is not shown

### Requirement: The driver puts a student in this van

Each student in the "Sem van" card SHALL offer "Colocar nesta van", asking for a
confirmation before calling the API with the van of the page.

#### Scenario: Confirmed

- **WHEN** the driver confirms
- **THEN** the student is put in the van, a notice confirms it and the list reloads

#### Scenario: Contract student

- **WHEN** the student comes from a contract
- **THEN** the confirmation says the van applies to the whole contract and cannot be changed later

#### Scenario: Refused by the API

- **WHEN** the API refuses (the contract already has a van, the van is no longer active)
- **THEN** its message is shown and the list reloads
