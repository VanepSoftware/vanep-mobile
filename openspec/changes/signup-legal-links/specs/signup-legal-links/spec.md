## ADDED Requirements

### Requirement: Legal documents readable before accepting

Every sign-up form with a terms checkbox SHALL link the Terms of Use and the
Privacy Policy inside the consent sentence.

#### Scenario: Opening a document

- **WHEN** the user taps "Terms of Use" or "Privacy Policy"
- **THEN** the matching official page opens in an in-app browser
- **AND** the checkbox keeps its value

#### Scenario: Accepting

- **WHEN** the user taps the checkbox or the sentence outside the links
- **THEN** the acceptance is toggled

#### Scenario: Page cannot be opened

- **WHEN** the page fails to open
- **THEN** an error message is shown and the form stays as it was
