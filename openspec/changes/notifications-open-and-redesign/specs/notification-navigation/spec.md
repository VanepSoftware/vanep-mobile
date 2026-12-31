## ADDED Requirements

### Requirement: A notification opens its own item
Tapping a push, a notification of the list or an App Link about a service request, a proposal or a contract SHALL open that negotiation or contract, for the family and for the driver, from the root of the shell.

#### Scenario: Driver opens a new request
- **WHEN** the driver taps a notification with the link `/deeplink/solicitacoes/{token}`
- **THEN** the driver negotiation of that request opens

#### Scenario: Family opens a declined request
- **WHEN** the family taps a notification with the link `/deeplink/solicitacoes/{token}`
- **THEN** the detail of that request opens, and not the proposals list

#### Scenario: Driver opens a requested adjustment
- **WHEN** the driver taps a notification with the link `/deeplink/propostas/{token}`
- **THEN** the negotiation of the proposal's service request opens

#### Scenario: Family opens a proposal
- **WHEN** the family taps a notification with the link `/deeplink/propostas/{token}`
- **THEN** the negotiation of that proposal opens in its current state

#### Scenario: Contract opened by each side
- **WHEN** the family or the driver taps a notification with the link `/deeplink/contratos/{token}`
- **THEN** that contract opens with the view of who tapped

#### Scenario: Back from the item
- **WHEN** the user goes back from the item opened by a notification
- **THEN** the shell is on screen, without the notifications page below

### Requirement: A target without a token keeps its list
A target that names no item SHALL open the list it opens today.

#### Scenario: Old proposal notification
- **WHEN** the driver taps a proposal notification without `deeplink` and without token
- **THEN** the Propostas tab opens

#### Scenario: Old contract notification
- **WHEN** the family taps a contract notification without `deeplink` and without token
- **THEN** the Vans tab opens

### Requirement: An item that cannot be opened is explained
When the item does not exist, belongs to someone else or cannot be read, the user MUST see a message and MUST NOT land on a list without explanation.

#### Scenario: Request of someone else
- **WHEN** the API answers 404 for the request of the link
- **THEN** the shell is on screen with "Esta negociação não está mais disponível."

#### Scenario: Proposal that no longer resolves
- **WHEN** the proposal of the link cannot be found
- **THEN** no screen opens and the shell shows the same message

#### Scenario: No connection on a proposal link
- **WHEN** the proposal cannot be read because there is no connection
- **THEN** no screen opens and the shell shows the connection message

### Requirement: The last tap wins
A target opened while an earlier one is still being resolved SHALL replace it.

#### Scenario: Two taps in a row
- **WHEN** the user opens a proposal link and, before it resolves, a contract link
- **THEN** only the contract opens
