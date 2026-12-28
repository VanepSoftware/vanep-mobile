## ADDED Requirements

### Requirement: Proposals and contracts renew themselves
The proposals and contracts screens, the negotiation in the chat and the tabs that show them MUST read their data again when they come back into view, and when the API signals on `/user/queue/negotiation-changes` that something changed. A screen covered by another page MUST wait for the way back. A read nobody asked for MUST keep what is on screen when it fails, and MUST NOT undo an action under way.

#### Scenario: Back from a contract that took the place of the acceptance
- **WHEN** the family accepts a proposal, signs the contract and goes back to the list
- **THEN** the list shows the new state without a pull to refresh

#### Scenario: The proposal arrives while the family waits
- **WHEN** the family is on a request without an answer and the driver sends a proposal
- **THEN** the screen shows the proposal
