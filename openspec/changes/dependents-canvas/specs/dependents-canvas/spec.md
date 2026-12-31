## ADDED Requirements

### Requirement: Van of the dependent

The detail SHALL say that a dependent has no van only after the vans are loaded.

#### Scenario: With a van

- **WHEN** the dependent travels in a van with a contract in progress
- **THEN** the van row opens the van and the contract row opens the contract

#### Scenario: Without a van

- **WHEN** the vans are loaded and none carries the dependent
- **THEN** the van row reads "Sem van" and does not respond to taps
- **AND** there is no contract row

#### Scenario: Vans unknown

- **WHEN** the vans are loading or could not be loaded
- **THEN** the van row does not say "Sem van", and there is no contract row
- **AND** tapping the van row loads the vans again

### Requirement: Steps of an incomplete profile

The incomplete profile card SHALL mark each step as done, next or pending, in
the same order as the wizard. The next step is the first one missing, which is
also the first one the wizard opens.

#### Scenario: Some steps done

- **WHEN** the birth date and the pickup are filled
- **THEN** both show as done, the school as the next step, and the days as pending

### Requirement: School days that did not load

The school days row SHALL retry the load when the school days did not load.

#### Scenario: Retry from the detail

- **WHEN** the family taps the row
- **THEN** the school days are loaded again and the editor does not open

### Requirement: Saving personal data

Personal data SHALL NOT be saved while a field shows an error.

#### Scenario: Field with an error

- **WHEN** a field has an error
- **THEN** the save button is disabled until that field is edited

### Requirement: Needed and optional personal data

Personal data SHALL show the name and the birth date apart from the optional
gender and CPF, and an empty name SHALL show a placeholder.

#### Scenario: New dependent

- **WHEN** the family opens the first step of the registration
- **THEN** the name is marked as required and shows a placeholder
- **AND** the birth date says it is needed to request a quote
