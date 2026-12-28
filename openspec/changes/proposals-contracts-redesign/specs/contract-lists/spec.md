## ADDED Requirements

### Requirement: Rows lead with the student
Each contract row SHALL show the students first and the other party under them, with the state at the right. The groups SHALL be Pendentes, Em andamento and Encerrados.

#### Scenario: Driver's list (m-10-2)
- **WHEN** the driver has one contract to sign and three signed
- **THEN** the first is in Pendentes with the time left and the others are in Em andamento

### Requirement: Search by student
The contract search SHALL accept the name of the student or of the other party.

#### Scenario: No result (m-10-4a)
- **WHEN** nothing matches
- **THEN** the page says so and keeps the search field with the text

### Requirement: Empty and error states
Empty lists and failures SHALL show the drawing, the title and the action of the canvas.

#### Scenario: Failure (r-11-9)
- **WHEN** the list does not load
- **THEN** the page shows the error state with "Tentar de novo"
