## ADDED Requirements

### Requirement: The page is about the theme only
The page opened by "Aparência" SHALL have the title "Aparência" and one card with the options Sistema, Claro and Escuro and the sentence that explains Sistema. It MUST NOT have a subtitle or the app version. Choosing an option SHALL keep working as before.

#### Scenario: Open the page
- **WHEN** the user opens "Aparência"
- **THEN** "Aparência" appears once, as the title, and the version does not appear

#### Scenario: Choose a theme
- **WHEN** the user chooses Escuro
- **THEN** the app turns dark at once and stays dark after it is reopened
