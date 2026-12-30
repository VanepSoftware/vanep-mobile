## ADDED Requirements

### Requirement: Removal under contract

The detail SHALL NOT offer the removal of a dependent with a contract in progress.

#### Scenario: Go to the contract

- **WHEN** the person taps "Remover dependente" and then "Ir para o contrato"
- **THEN** the contract opens and the dependent is not removed

#### Scenario: Dismiss

- **WHEN** the person taps "Agora não"
- **THEN** the notice closes and nothing changes

### Requirement: Editors locked by the contract

School, school days and pickup SHALL open with their data and SHALL NOT change
while the dependent has a contract in progress.

#### Scenario: Try to change

- **WHEN** the person taps another school, a day, a shift, the address, the map
  or the locked save button
- **THEN** a notice explains that the contract has to change
- **AND** the value on the screen stays the same

#### Scenario: Search stays free

- **WHEN** the person searches for a school
- **THEN** the results show as usual

#### Scenario: Request a change

- **WHEN** the person taps "Solicitar alteração" on the notice
- **THEN** the coming soon page opens

### Requirement: Incomplete profile under contract

"Completar cadastro" SHALL offer only what the contract does not lock.

#### Scenario: Birth date missing

- **WHEN** the birth date and the school are missing
- **THEN** only the birth date is asked

#### Scenario: Only locked data missing

- **WHEN** everything missing is locked by the contract
- **THEN** a notice explains that the contract has to change

### Requirement: Contract closed meanwhile

The detail SHALL read the vans again when it comes back into view.

#### Scenario: Contract refused

- **WHEN** the person refuses the contract opened from the dependent and goes back
- **THEN** the removal asks for confirmation and the editors open unlocked

### Requirement: Contract not known

The screens SHALL work as without a contract while the vans are not loaded. The
API keeps refusing the change on save.

#### Scenario: Vans did not load

- **WHEN** the vans could not be loaded
- **THEN** the editors open unlocked and the removal asks for confirmation
