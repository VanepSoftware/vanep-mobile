## ADDED Requirements

### Requirement: Clients have no rating in the account menu
The account menu of a client SHALL show name, e-mail and photo, without a rating.

#### Scenario: Summary loaded
- **WHEN** the summary of a client arrives, with or without a `rating`
- **THEN** no star and no rating show

#### Scenario: Summary loading
- **WHEN** the summary of a client is loading
- **THEN** only the photo is a skeleton

#### Scenario: Driver
- **WHEN** a driver opens the account menu
- **THEN** the rating and the city show as before
