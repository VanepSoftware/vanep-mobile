# Sign-up: driver without CNPJ (VAN-102)

## Why

Some drivers have no CNPJ: they work under their CPF for the person who owns
the van. The sign-up already accepts an empty CNPJ, but the field label
("CNPJ (próprio ou da empresa)") reads as required, and an incomplete number is
only rejected, if at all, by the server.

## What changes

- The CNPJ field of the driver sign-up is labelled optional and explains that
  who drives someone else's van can leave it blank.
- A filled CNPJ must have 14 digits; the error shows under the field before the
  form is sent.
- The sign-up and the professional data edit share the same rule.

## Out of scope

- Registering or linking the owner of the van.
- Check-digit validation of the CNPJ.
- Vehicle document review rules.
- The web sign-up form served by the API; no API change.
