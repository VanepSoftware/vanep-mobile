## ADDED Requirements

### Requirement: Occupancy of the selected van

The van central SHALL show, for the selected van, the passengers per shift of
that van.

#### Scenario: Several vans

- **WHEN** a driver with more than one van selects one of them
- **THEN** its card shows that van's passengers per shift against its capacity

#### Scenario: One van failing

- **WHEN** the occupancy of one van cannot be loaded
- **THEN** its card says the occupancy cannot be loaded now
- **AND** the other vans still show theirs

### Requirement: Students entry follows the selected van

The students entry of the van central SHALL summarize the students of the selected
van, the same list it opens.

#### Scenario: Several vans

- **WHEN** a driver with more than one van selects one of them
- **THEN** the students entry counts the students of that van
