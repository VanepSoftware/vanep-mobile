## ADDED Requirements

### Requirement: Privacidade in the account menu
The account menu of guardian, driver and assistant SHALL have "Privacidade", and it SHALL open a page with "Alterar senha", "Termos de Uso" and "Política de Privacidade".

#### Scenario: Legal pages
- **WHEN** the person taps "Termos de Uso" or "Política de Privacidade"
- **THEN** the matching page of the website opens

#### Scenario: Account that only uses Google
- **WHEN** the API says the account has no password, or does not say
- **THEN** "Alterar senha" is not in the list

### Requirement: Change the password
The app SHALL ask for the current password, the new password and its confirmation, and SHALL only call the API when all three are valid.

#### Scenario: Password changed
- **WHEN** the API accepts the change
- **THEN** the person is back in Privacidade, still signed in, with "Senha alterada."

#### Scenario: Wrong current password
- **WHEN** the API refuses the current password
- **THEN** "Senha atual incorreta." shows under that field, the password stays the same and what was typed stays filled in

#### Scenario: New password breaks a rule
- **WHEN** the new password misses a requirement or the confirmation differs
- **THEN** the field shows why and the API is not called

#### Scenario: Too many wrong passwords
- **WHEN** the API locks the change
- **THEN** the app tells the person to try again later

#### Scenario: Tapping save twice
- **WHEN** the person taps "Salvar" again while the change is running
- **THEN** only one request is sent

### Requirement: Forgotten current password
"Esqueci minha senha atual" SHALL open the existing e-mail code flow with the e-mail of the account filled in.

#### Scenario: Password set by code while signed in
- **WHEN** the code is accepted
- **THEN** the person is back in Privacidade, still signed in, with "Senha alterada."
