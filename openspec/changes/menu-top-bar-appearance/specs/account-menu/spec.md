## ADDED Requirements

### Requirement: The menu only shows what opens
Every entry of the account menu SHALL open something, and no entry SHALL be greyed out. The entries SHALL be, in this order: "Conta" with "Dados pessoais", and also "Dados profissionais" for the driver; "Serviços" with "Minhas vans", only for the assistant; "App" with "Aparência"; and "Sair", in a group without a title. "Formas de pagamento", "Privacidade" and "Ajuda" MUST NOT appear.

#### Scenario: Family
- **WHEN** a family member opens the menu
- **THEN** it shows Dados pessoais, Aparência and Sair

#### Scenario: Driver
- **WHEN** a driver opens the menu
- **THEN** it shows Dados pessoais, Dados profissionais with a badge icon, Aparência and Sair

#### Scenario: Assistant
- **WHEN** an assistant opens the menu
- **THEN** it shows Dados pessoais, Minhas vans, Aparência and Sair

#### Scenario: Appearance
- **WHEN** the user taps "Aparência", which has a moon icon
- **THEN** the Appearance page opens

### Requirement: The rating follows the language
The rating in the header SHALL have one decimal place with the separator of the language of the app.

#### Scenario: Portuguese
- **WHEN** the rating is 4.9 and the app is in Portuguese
- **THEN** the header shows "4,9"

### Requirement: The version is at the foot of the menu
The menu SHALL show the version and the build number of the installed app, centered at its foot and visible without scrolling, for every role.

#### Scenario: Version
- **WHEN** the installed version is 1.4.0, build 29
- **THEN** the foot of the menu shows "Versão 1.4.0 (build 29)"
