## ADDED Requirements

### Requirement: Account only with the right code

The app SHALL create a password account only with the code sent to its e-mail.

#### Scenario: Right code

- **WHEN** the person taps "Criar conta" and types the code they received
- **THEN** the account is created and they go in signed in

#### Scenario: Wrong or expired code

- **WHEN** the code is refused
- **THEN** the screen says so and the person can type again or ask for a new one

#### Scenario: Signed up but not signed in

- **WHEN** the account is created and the sign-in fails
- **THEN** the person goes to the login with a notice that the e-mail is confirmed

#### Scenario: Google

- **WHEN** the sign-up comes from Google
- **THEN** no code is asked for

### Requirement: Correct the e-mail

The code screen of the sign-up SHALL lead back to the form.

#### Scenario: Another e-mail

- **WHEN** the person taps "Corrigir", changes the e-mail and taps "Continuar"
- **THEN** they are back at the review with the other data kept
- **AND** "Criar conta" sends a new code to the new e-mail

#### Scenario: Same e-mail

- **WHEN** the person goes back and returns without changing the e-mail
- **THEN** no new code is sent and the countdown goes on

#### Scenario: Data taken meanwhile

- **WHEN** the API refuses the e-mail, CPF or phone as already taken
- **THEN** the form opens at that field with the reason

### Requirement: Limits on sending

The code screen SHALL say when a new code can be asked for.

#### Scenario: Wait between codes

- **WHEN** a code was sent less than a minute ago
- **THEN** the screen counts down until the next one, also after the person
  spent time in another app

#### Scenario: Daily limit

- **WHEN** the daily limit of codes is reached
- **THEN** a yellow card takes the place of "Reenviar código" and says the day
  and time of the next one
- **AND** the last code can still be typed

### Requirement: Sign-up kept on the phone

While the code is pending, the app SHALL keep the sign-up on the phone for 30
minutes, without the password.

#### Scenario: App closed by the phone

- **WHEN** the person opens the sign-up of the same type again within 30 minutes
- **THEN** the form is filled in, only the password is missing, and "Continuar"
  leads to the review
- **AND** the code already sent still works

#### Scenario: No longer needed

- **WHEN** the account is created, the person leaves the sign-up or 30 minutes
  pass
- **THEN** the kept data is removed
