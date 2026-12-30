## ADDED Requirements

### Requirement: CNPJ is optional for drivers

The driver sign-up SHALL present the CNPJ as optional and SHALL accept a driver
who leaves it blank.

#### Scenario: Blank CNPJ

- **WHEN** a driver completes the sign-up without a CNPJ
- **THEN** the account is created
- **AND** no CNPJ is sent to the API

#### Scenario: Incomplete CNPJ

- **WHEN** the CNPJ is filled with anything other than 14 digits
- **THEN** the form is not sent
- **AND** an error is shown under the CNPJ field
