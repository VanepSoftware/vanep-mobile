## Purpose

Lê o estado da assinatura que o back manda com o contrato e fala com as três rotas novas da VAN-32: o link de assinatura, a recusa e o PDF assinado. Cada resposta do back vira um valor do domínio, e nenhuma tela lê JSON nem `code` (design D1, D2 e D3).

## ADDED Requirements

### Requirement: O contrato traz o estado da assinatura

`Contract` SHALL expor `signature` (`ContractSignature?`), `driverToken` e `createdAt`. `ContractSignature` SHALL ter:

- `status` (`SignatureStatus`);
- `sendFailureCode` (`SignatureSendFailureCode?`);
- `sentAt`, `clientSignedAt`, `driverSignedAt` e `deadlineAt`;
- `signedPdfSha256`;
- `cancelReason` (`ContractCancelReason`);
- `refusalReason` (`ContractRefusalReason`).

`signature: null` (contrato do admin) SHALL ser lido como nulo. O `refusalNote` SHALL NOT ser lido.

#### Scenario: Responsável já assinou

- **WHEN** o back manda `signature.status: "AWAITING_DRIVER"` com `clientSignedAt` e `deadlineAt`
- **THEN** o contrato tem `signature.status == awaitingDriver`, `clientSignedAt` preenchido e o mesmo `deadlineAt`

#### Scenario: Contrato do admin

- **WHEN** o back manda `signature: null`
- **THEN** `contract.signature` é nulo

### Requirement: Enums da assinatura tolerantes a valores novos

`SignatureStatus` (os 7 status do back, incluindo `SEND_FAILED`), `SignatureSendFailureCode` (`INVALID_CLIENT_EMAIL`, `INVALID_DRIVER_EMAIL`, `INVALID_SIGNER_EMAIL`; desconhecido → `unknown`), `ContractCancelReason` (os 5 motivos) e `ContractRefusalReason` (os 7 motivos) SHALL ler o `apiName` do back. Um valor desconhecido em `SignatureStatus`, `ContractCancelReason` ou `ContractRefusalReason` SHALL virar `null`, sem quebrar a leitura do contrato.

#### Scenario: Status novo do back

- **WHEN** o back manda `signature.status: "ON_HOLD"`
- **THEN** o contrato é lido com `signature.status == null` e o resto continua legível

### Requirement: Motivos de recusa por papel

`ContractRefusalReason` SHALL saber quem pode usar cada motivo, como no back:

- `foundAnotherTransport`, `noLongerNeeded` e `disagreeWithTerms`: só o responsável;
- `noSeats` e `cannotServeRoute`: só o motorista;
- `wrongContractData` e `other`: os dois.

`reasonsFor(viewer)` SHALL devolver os motivos do papel na ordem da folha, com `other` por último.

#### Scenario: Motivos do motorista

- **WHEN** a folha pede os motivos do motorista
- **THEN** recebe `noSeats`, `cannotServeRoute`, `wrongContractData` e `other`, nessa ordem

### Requirement: Vez e assinatura de quem lê

O domínio SHALL expor `isViewerTurn` e `hasViewerSigned` como funções puras sobre `ContractSignature` e `ContractViewer`:

- a vez é do responsável em `awaitingClient` e do motorista em `awaitingDriver`;
- quem lê assinou quando tem o próprio horário de assinatura.

Nenhuma página e nenhum widget SHALL comparar o status da assinatura.

#### Scenario: Motorista antes da vez

- **WHEN** o status é `awaitingClient` e quem lê é o motorista
- **THEN** `isViewerTurn` é falso

### Requirement: Quem pode recusar

`canViewerRefuse` SHALL ser verdadeiro quando o status é `notSent`, `sendFailed`, `awaitingClient` ou `awaitingDriver` e quem lê não assinou. O motorista pode recusar antes da vez dele.

#### Scenario: O motorista recusa antes da vez

- **WHEN** o status é `awaitingClient` e quem lê é o motorista
- **THEN** `canViewerRefuse` é verdadeiro

#### Scenario: Quem assinou não recusa

- **WHEN** o status é `awaitingDriver` e quem lê é o responsável
- **THEN** `canViewerRefuse` é falso

### Requirement: Escopo da falha de envio por papel

O domínio SHALL expor `signatureSendFailureScopeOf(signature, viewer)` devolvendo `SignatureSendFailureScope?` (`null` fora de `sendFailed`), e em `sendFailed`:

- `viewerEmail`: `invalidClientEmail` para o responsável, `invalidDriverEmail` para o motorista ou `invalidSignerEmail` para ambos;
- `otherParty`: `invalidClientEmail` para o motorista ou `invalidDriverEmail` para o responsável;
- `technical`: `unknown` ou `null`.

#### Scenario: E-mail inválido do motorista lido pelo responsável

- **WHEN** o responsável lê uma assinatura com `invalidDriverEmail`
- **THEN** `signatureSendFailureScopeOf` devolve `otherParty`

### Requirement: Quem perdeu o prazo

`missedDeadlineParty` SHALL apontar, num contrato cancelado com `signatureExpired`, o responsável quando `clientSignedAt` é nulo e o motorista nos outros casos.

#### Scenario: O prazo do motorista venceu

- **WHEN** o contrato foi cancelado com `signatureExpired` e tem `clientSignedAt`
- **THEN** `missedDeadlineParty` é o motorista

### Requirement: Cancelado depois de assinado

`wasCancelledAfterSigning` SHALL ser verdadeiro num contrato cancelado com `adminCancelled`, `clientSignedAt` e `driverSignedAt`, e falso em qualquer outro caso, inclusive `slotTaken` com as duas assinaturas.

#### Scenario: A equipe cancelou um contrato que já valia

- **WHEN** o contrato foi cancelado com `adminCancelled` e tem as duas assinaturas
- **THEN** `wasCancelledAfterSigning` é verdadeiro

#### Scenario: Vaga preenchida com as duas assinaturas

- **WHEN** o contrato foi cancelado com `slotTaken` e tem as duas assinaturas
- **THEN** `wasCancelledAfterSigning` é falso

### Requirement: Link de assinatura

`FindSignatureLink(token)` SHALL fazer `GET /api/contracts/{token}/signature-link` e devolver `SignatureLink(url, deadlineAt)` ou uma `SignatureLinkFailure`. O link SHALL NOT ser guardado em cache nem em disco: cada pedido vai ao back.

#### Scenario: Pedido duas vezes

- **WHEN** o app pede o link duas vezes para o mesmo contrato
- **THEN** são feitas duas requisições ao back

### Requirement: Falhas do link

Cada resposta do link SHALL virar uma `SignatureLinkFailure` própria:

- os 409 pelo `code`: `not_sent` → `notSent`, `send_failed` → `sendFailed`, `disabled` → `disabled`, `not_your_turn` → `notYourTurn`, `already_signed` → `alreadySigned`, `not_awaiting` → `notAwaiting`;
- 403 → `forbidden`; 404 → `notFound`;
- sem resposta → `network`;
- o resto → `unexpected`.

#### Scenario: Assinatura desligada

- **WHEN** o back responde 409 com `code` `contract.signature.disabled`
- **THEN** o use case devolve `SignatureLinkFailure.disabled`

### Requirement: Recusa

`RefuseContract(token, ContractRefusal)` SHALL fazer `POST /api/contracts/{token}/refuse` com o `apiName` do motivo e devolver o `Contract` da resposta. O texto SHALL ir só com `other`, sem espaços nas pontas. `ContractRefusal` SHALL recusar `other` com texto vazio ou com mais de 280 caracteres.

#### Scenario: Recusa por outro motivo leva o texto

- **WHEN** o motorista recusa com `other` e o texto "  A rota mudou  "
- **THEN** o corpo enviado é `{"reason": "OTHER", "note": "A rota mudou"}`

#### Scenario: Motivo da lista não leva texto

- **WHEN** o responsável recusa com `foundAnotherTransport`
- **THEN** o corpo enviado é `{"reason": "FOUND_ANOTHER_TRANSPORT"}`

### Requirement: Falhas da recusa

Cada resposta da recusa SHALL virar uma `ContractRefusalFailure` própria:

- 503 `provider_unavailable` → `providerUnavailable`;
- 409 `contract.refusal.already_signed` → `alreadySigned`;
- 409 `contract.signature.not_awaiting` → `notAwaiting`;
- 409 `contract.signature.disabled` → `disabled`;
- 422 `contract.refusal.reason_not_allowed` → `reasonNotAllowed`;
- 422 `note_required` → `noteRequired`;
- 400 no campo `note` → `noteTooLong`;
- 403 → `forbidden`; 404 → `notFound`;
- sem resposta → `network`;
- o resto → `unexpected`.

#### Scenario: Serviço fora

- **WHEN** o back responde 503 com `code` `contract.signature.provider_unavailable`
- **THEN** o use case devolve `ContractRefusalFailure.providerUnavailable`

### Requirement: PDF assinado

`DownloadSignedContractDocument(token, version)` SHALL fazer `GET /api/contracts/{token}/document/signed?v=<signedPdfSha256>` e devolver um `ContractPdf`. O arquivo SHALL ficar no cache pelo token e pela versão, separado do PDF original. O 409 `contract.signature.not_signed`, inclusive com o corpo em bytes, SHALL virar `ContractFailure.signedDocumentNotReady` e não SHALL gravar nada no cache.

#### Scenario: Mesmo arquivo assinado

- **WHEN** o PDF assinado da versão `abc` já está no cache
- **THEN** o use case devolve o arquivo sem requisição

#### Scenario: Ainda sem arquivo assinado

- **WHEN** o back responde 409 com `code` `contract.signature.not_signed` no corpo em bytes
- **THEN** o use case devolve `signedDocumentNotReady` e o cache não muda
