## Why

The proposal, signature and contract screens were redesigned in the canvas "Vanep — Telas Mobile" for the client and the driver (VAN-158). The app still has the previous screens: long pages, one style per state, free text where the canvas has choices.

## What Changes

- **Contracts and signature, both sides:** every state of a contract uses the same page shape (drawing, title, deadline, signatures timeline, summary in one card, actions). The lists lead with the student and gain the search by student.
- **Client proposals:** quote request, list, request, proposal, versions as a sheet, adjustment by type, accept, decline with a reason and accepted page.
- **Driver proposals:** list with "Novo", request with the van on top, a new proposal in four steps with a local draft, sent page, adjustment by type with Accept, Propose and Keep, and ending the negotiation with a reason.
- **Conversation cards** follow the same labels and prices.
- **BREAKING (API):** reads `declineReason` + `declineNote`, `pendingAdjustments` and `suggestion`; stops reading `suggestedValue` and `hasPendingAdjustment`.

**Coming soon in the app** (opens the existing page): Ver parcelas, Pedir alteração, Cancelar contrato (signed), Falar com o suporte.

**Not in the app:** paid installments, the driver's net amount and Vanep's fee, renewal, price per student, extra time on the route, sharing by link. In force, the contract shows the monthly amount and the due day where the canvas shows the payments.

## Impact

- Modules `contracts`, `client_proposals`, `driver_proposals`, `negotiations`, `conversations`, and shared widgets in `lib/core/ui`.
- API: change with the same name in `vanep-api-java`.
