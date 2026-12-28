## Context

The canvas is the visual source. Screens are cited as `r-<n>` (client) and `m-<n>` (driver).

## Decisions

### D1. One page shape for every contract state
A contract state is described by a view model (drawing, title, text, deadline, timeline, actions) built by a pure function per state, and one page renders it for both sides. What changes between client and driver is copy and permissions, not widgets.

### D2. Shared pieces live in `lib/core/ui`
The hero card (drawing, title, text and an optional deadline), the deadline card (yellow; red in the last hours), the linked timeline, the red closed card and the empty and error states with a drawing are used by more than one module, so they are core widgets. Drawings are SVG assets in `VanepIllustrationAsset`, taken from the canvas sheet `r-14-1`.

### D3. Adjustment as a sealed type
`ProposalAdjustmentSuggestion` is a sealed class with one case per field (price, installments, period, schedule). The DTO reads it from `field`; an unknown field or a shape that does not match reads as "other", never as a crash.

### D4. Accepting an adjustment is a new version
There is no route to accept. The app copies the current proposal, applies every pending suggestion and sends it as a new version through the same use case as the composer. If a suggestion cannot be applied (for example, the van's documents expired) the driver lands on the review step with the draft filled.

### D5. The composer is four steps over one draft
Values, Days and times, Conditions, Review. One cubit owns the draft; a step only says which part is on screen and whether it is complete. The draft is kept locally per request in `SharedPreferences` until the proposal is sent, so leaving does not lose the work. It is a convenience: a draft that cannot be read is dropped.

### D6. "Use these conditions always"
The default conditions (van, due day, reservation fee policy, adjustment, cancellation) are stored on the device. Nothing in the API changes.

### D7. One monthly price for all students
The canvas shows a price per student. The API has one amount per proposal, so the app shows and asks for one monthly amount.

### D8. The van appears to the client after both signatures
Proposal screens show the driver and never the van. The signed contract shows model, year and plate.

### D9. "Novo"
A request is new while `openedAt` is null. Opening the request page calls the open route once; a failure is silent, because it only affects the label.

### D10. Neutral copy
A cancelled contract is one red card with the reason and "Este contrato não tem validade." No text names the other party as at fault.

## Risks

- The old composer page has 980 lines and many tests; it is replaced, not wrapped.
