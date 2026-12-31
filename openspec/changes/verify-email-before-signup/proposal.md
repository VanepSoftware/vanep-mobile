# Confirm the e-mail before creating the account (VAN-180)

## Why

The account was created first and the code came after. Someone who typed the
wrong e-mail got stuck: the code never arrived and the CPF was already taken by
an account they could not open.

## What changes

- "Criar conta" asks for the code. The account is created only with the right
  code, and the person goes in signed in.
- The code screen leads back to the form to correct the e-mail, with everything
  still filled in.
- The daily limit of codes shows when a new one can be asked for.
- The sign-up is kept on the phone, without the password, while the code is
  pending. If the phone closes the app, only the password is asked again.

## Out of scope

- Google sign-up: Google already confirmed the e-mail.
- Web sign-up.
- Accounts created before this change, which keep confirming from the login.

## Dependency graph

    auth/domain (code, draft, use cases)
      ├── auth/data (route, failures, secure storage)
      └── auth/presentation (sign-up, code screen)

## PR plan

| PR | Contents | Depends on | Parallel with |
| --- | --- | --- | --- |
| 1 | The whole flow | API VAN-180 | — |

The new API refuses a sign-up without a code and the old one does not know the
code route, so the flow cannot be released in parts.
