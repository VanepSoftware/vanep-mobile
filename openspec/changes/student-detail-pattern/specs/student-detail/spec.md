## ADDED Requirements

### Requirement: Students as rows
Every screen in this change that shows students SHALL show each one as a row with an avatar and the name. Client screens SHALL show the full name without the age. Driver screens SHALL show the first name before acceptance and the full name on a contract, with the age under the name when the API sends it. A row that opens the student detail SHALL show a chevron.

#### Scenario: Client opens a proposal
- **WHEN** the client opens a proposal for Pedro Oliveira
- **THEN** the Student section shows "Pedro Oliveira" with a chevron and no age, and no days, legs or times

#### Scenario: Driver opens a request
- **WHEN** the driver opens a request for Theo, 7 years old
- **THEN** the Students section shows "Theo" with "7 anos" under it and a chevron, and no route or days section

#### Scenario: Client request without proposal
- **WHEN** the client opens a closed request without a proposal
- **THEN** each student shows the full name and the school, without chevron, and the start date has its own section

### Requirement: Student detail
The student detail SHALL show, in this order: the header (name, and the age for the driver), School (name and address), Pickup, Days and legs (seven weekdays, each school day with its shift and Ida/Volta). Each selected leg with a time SHALL show the time of that day, even when every day has the same time. The wait at the stop SHALL be one row in Pickup. A missing school address, pickup, time or wait SHALL hide only that line.

#### Scenario: Client proposal detail (D1)
- **WHEN** the client opens a student from a proposal
- **THEN** Pickup shows the full address, the wait at the stop and a note that the driver sees only the neighborhood until acceptance, and each leg of each day shows its time

#### Scenario: Driver request detail (D4)
- **WHEN** the driver opens a student from a request
- **THEN** Pickup shows only the neighborhood and the city with a note that the full name and address come after acceptance

#### Scenario: Times that change by day (D2, D5)
- **WHEN** a student of a contract boards at 11:50 on Monday and at 13:00 on Tuesday, leaves school at 18:00, and the driver waits 10 minutes
- **THEN** Monday shows "Ida 11:50" and "Volta 18:00", Tuesday shows "Ida 13:00" and "Volta 18:00", and Pickup shows "Espera no ponto · até 10 min"; the driver also sees the age

#### Scenario: Leg not taken after the request is sent
- **WHEN** a student of a sent request, proposal or contract goes to school on Wednesday but takes no Volta
- **THEN** Wednesday shows the Ida chip and a dash in place of Volta

#### Scenario: Contract detail without tolerance
- **WHEN** the API sends no wait tolerance
- **THEN** Pickup shows no wait row and the legs still show their times

### Requirement: Quote request students
The quote request SHALL list the dependents as checkbox rows. A selected ready dependent SHALL show a chevron that opens the request detail, where the legs of each school day can be toggled. An incomplete dependent SHALL show "Cadastro incompleto" with a warning icon and a chevron that opens the completion flow; it cannot be selected.

#### Scenario: Edit the legs of a selected student
- **WHEN** the client opens a selected student and turns off Volta on Wednesday
- **THEN** the request draft no longer has the Wednesday return leg for that student

#### Scenario: Incomplete dependent
- **WHEN** a dependent has an incomplete registration
- **THEN** the row shows "Cadastro incompleto" with a warning icon, the checkbox is disabled and the chevron opens the completion flow

### Requirement: Driver request screen
The driver request screen SHALL show the client's first name in the app bar caption and the chat as an app bar icon. While the request waits for an answer, a top card SHALL show "Pedido novo" with the time left to answer, above the client's initial and first name; "Recusar pedido" SHALL come at the end of the body and the footer SHALL hold only "Montar proposta". The start date SHALL be an "Início" section with "A partir de". Each requested shift with a van SHALL get an "Ocupação · <turno>" section with the van model and plate, the occupancy and a bar where the request seats show in a lighter blue. The family message SHALL show in quotes.

#### Scenario: Open request
- **WHEN** the driver opens a request that expires in 2 days
- **THEN** the top card shows "PEDIDO NOVO" and "Expira em 2 dias" above the client's first name, the body ends with "Recusar pedido" and the footer shows only "Montar proposta"

#### Scenario: Request over the van capacity
- **WHEN** the van has 14 of 15 seats taken in the afternoon and the request adds 2
- **THEN** the "Ocupação · Tarde" section shows "Acima da lotação: 16 de 15"

#### Scenario: Answered request
- **WHEN** the request was already answered
- **THEN** there is no status line, no "Recusar pedido" and no footer

### Requirement: Dependent detail van and contract rows
The dependent detail SHALL show a green check on the Van row when the dependent has a van, and the contract row SHALL show "Em vigor até dd/mm/aaaa" when the van contract is active and open the contract detail when the van has a contract. The dependents list SHALL show only the full name and, when incomplete, the warning.

#### Scenario: Dependent with an active contract
- **WHEN** the dependent's van has an active contract ending on 17/12/2026
- **THEN** the Van row shows the green check and the contract row shows "Em vigor até 17/12/2026"

#### Scenario: Open the contract from the dependent
- **WHEN** the client taps the contract row of a dependent whose van has a contract
- **THEN** the contract detail opens
