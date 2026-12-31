# Design

## Decisions

- **The API failures for the wait and the daily limit are not errors here.** In
  both cases an earlier code still stands, so `RequestSignupCode` answers with a
  `SignupCode` that says when the next one can be asked for.
- **One code screen.** The sign-up and the login share the cubit and the page.
  What differs (confirm, send) comes in as two functions.
- **The sign-up stays under the code screen.** Going back needs no reload, and
  the same code is used while the e-mail does not change and it has not expired.
- **The countdown follows the clock**, not the ticks: timers stop while the
  person is in the e-mail app.
- **The draft lives in the secure storage**, because it has the CPF. It never
  has the password, lasts 30 minutes and is removed when the account is created
  or when the person leaves the sign-up.
- **A draft that cannot be read is no draft.** It is a convenience and never
  stops a sign-up.
