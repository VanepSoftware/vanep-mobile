# Privacidade and Alterar senha (VAN-173)

## Why

A signed-in person can only change the password through the "forgot my
password" code. The canvas has the screens (Globais, Conta: 6l, 6n, 6o, 6p) and
the API now has the route (vanep-api-java #462).

## What changes

- "Privacidade" in the account menu opens 6l, for guardian, driver and
  assistant. It replaces the greyed-out "Privacidade e segurança".
- 6l lists "Alterar senha", "Termos de Uso" and "Política de Privacidade".
- "Alterar senha" (6n) asks for the current password, the new one and its
  confirmation, and shows the three password requirements.
- A wrong current password shows "Senha atual incorreta." under the field (6o).
- After the change the person is back in Privacidade with "Senha alterada." (6p).
- "Esqueci minha senha atual" opens the code flow that already exists.
- Accounts that only use Google do not see "Alterar senha".

## Out of scope

- "Excluir conta", which 6l also lists: it belongs to VAN-90. The row comes with
  that screen, so nothing in the list is a dead end.
- The rest of the menu, which VAN-161 is reworking.
- Ending the other sessions when the password is changed by code.

## Dependency graph

    auth/domain (hasPassword, account field and issue, ChangePassword)
      ├── auth/data (route, failures)
      └── auth/presentation (Privacidade, Alterar senha, menu entry)

## PR plan

| PR | Contents | Depends on | Parallel with |
| --- | --- | --- | --- |
| 1 | The whole flow | API #462 | VAN-161 (both edit the account menu) |

One PR, as in VAN-180: about 5 new files, under the 600-line cap, and the menu
entry is only useful with both screens behind it.
