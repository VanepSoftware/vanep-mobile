## ADDED Requirements

### Requirement: Negotiation cards in the conversation (r-12-*, m-12-*)
The cards SHALL show the price as "R$ 300/mês · 12x", say what changed in an adjustment, and have the state of a proposal that did not load.

#### Scenario: Adjustment (m-12-1)
- **WHEN** the family asked for a new price
- **THEN** the driver's card shows the current and the new price, "Manter atual" and "Nova versão"
- **AND** the banner above the conversation keeps "Responder", which opens the negotiation
