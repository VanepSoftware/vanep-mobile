# Design

## Decisions

- **`hasPassword` comes from `GET /api/user/me` and is false when missing.** An
  API without the field does not have the route either.
- **The wrong current password is a field issue**, not a feedback message: the
  API answers 400 `auth.password.current.incorrect` and 6o shows it under the
  field. Typing in the field clears it.
- **The lock after five wrong passwords uses the feedback surface**, with the
  text the app already has for too many attempts.
- **The password rules are the ones of the reset** (8 characters, one uppercase
  letter, one special character), reusing `passwordIssueOf`,
  `passwordConfirmationIssueOf` and `PasswordRequirementsChecklist`.
- **The reset flow learns where to go when it ends.** Today it goes to the first
  route and says "Entre com a nova senha", which is wrong for someone signed in.
  Opened from Alterar senha, it goes back to Privacidade with "Senha alterada.".
- **The reset opens with the e-mail of the account filled in.**
- **Passwords live only in the state of the screen** and are never stored or
  logged.
- **Privacidade follows the session profile while it is open**, because
  `hasPassword` may only arrive with the refresh that opening the menu starts.
- **The page cannot be left while the change is running**: leaving would hide
  whether the password was changed.
- **"Next" on the keyboard skips the eye of a password field**, in every screen
  that has one. It used to stop there instead of on the next field.
- **The fields are one focus group**: with the keyboard open "Salvar" sits above
  the last field, and "next" would jump to it.
- **The legal pages use `LegalPageOpener`**, the same as the sign-up.

## Risks

- The API ends the other sessions and keeps the one whose access token made the
  request. If that token is renewed while the change is running, this session
  could end too and the person would sign in again.
- VAN-161 removes "Privacidade e segurança" from the same builder. Whoever
  merges second keeps "Privacidade" and drops the old entry.
