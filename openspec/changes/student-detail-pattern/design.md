## Context

The pattern comes from the canvas study "Padrão do aluno" (D1–D6, A1–A8, R2, R2a, R9, R10). The API adds the missing fields in `student-detail-pattern`. Several modules already render students in their own way (`DetailStudentsSection`, `DriverStudentsSection`, `ContractStudentCardView`, `ClientVanDependentsSection`, `QuoteStudentOption`).

## Goals / Non-Goals

**Goals:** one student detail screen and one student row used by every context; read the new API fields without breaking when they are missing.

**Non-Goals:** the assistant detail (D6), contract renewal (A7), legs locked by an active contract, per-student value, new endpoints.

## Decisions

### D1. Shared UI in `lib/core/ui/vanep_student_detail.dart`
The screen takes a presentation model (`VanepStudentDetailContent`: name, age label, school place, pickup place, pickup rows, pickup note, days). Each module maps its entity to the model in its `presentation/formatters/`, so the screen has no module imports (R02) and the mapping is unit-tested. Student rows reuse `VanepMenuCard` with an avatar as leading (R10a).

### D2. Days and legs as rows
`VanepStudentDaysCard` renders the seven weekdays: a school day shows the shift and two leg chips (Ida, Volta); any other day shows the no-class icon. The chips toggle only when the caller passes `onToggled` (R2a); elsewhere a leg the student does not take shows a dash in place of its chip. The existing week grid stays for the screens out of this change.

### D3. One address contract
`PostalAddress` (core domain) is the read model of the API `AddressResponseDTO`; `PostalAddressDto` (core data) reads it. `DependentAddress` now extends `PostalAddress`, so `postalAddressFieldsOf` formats both (R06a).

### D4. Times per day in the legs
Every day shows its own times, even when they repeat: the screen is built for the student whose days and times change, and never summarizes them ("Seg–Sex 06:40"). A selected leg with a time shows it under the leg name (Ida = pickup at home, Volta = school departure), without the check, since the time already sets it apart. When a day has two slots of the same leg, the earliest time shows. Legs without times (request, R2a) keep the check. The driver's wait tolerance, read live by the API, is the same every day, so it is one row in the Pickup card ("Espera no ponto · até N min") and is hidden without a tolerance. `LegTimes` moves from `negotiations` to `core/domain/schedule` because the proposal comparison uses it too.

### D5. Age only for the driver
Client screens show no age; the API sends `dependentAge` on contract items to both parties, and the mapper ignores it for the client.

### D6. Driver proposal and adjustment use the proposal item
The driver proposal and the adjustment screen open the detail from the proposal item (days and times from the slots, plus the wait), because the proposal can differ from the request.

### D7. R2a edits the live draft
R2a is pushed with the `QuoteRequestCubit` of R2 and rebuilds from its state; toggling a leg dispatches `toggleLeg`. "Concluir" pops.

### D8. Driver request keeps the first name of the client
The A5 top card and app bar show the client's first name, the one the API sends to the driver before the acceptance; the full name stays out, like the students' surnames. The occupancy bar shows the request seats in a lighter blue instead of an "Após o aceite" line; only going over capacity gets a line ("Acima da lotação").

## Risks / Trade-offs

- [The API ships after the app] → every new field is nullable; the detail hides the address or the wait it does not have.
- [Removing the contract schedule table] → the times per day are still in the detail (one per leg) and in the PDF.
