## Purpose

Lê o contrato gerado no aceite, o resumo das cláusulas em destaque e o PDF, para o responsável e para o motorista, por um repositório só, usado por todas as telas de contrato e pelo `client_vans`.

## ADDED Requirements

### Requirement: Repositório de contratos

O `ContractRepository` SHALL expor, cada operação devolvendo `Result<ContractFailure, T>`:

| Operação | Requisição |
|---|---|
| `findContract(token)` | `GET /api/contracts/{token}` |
| `findSummary(token)` | `GET /api/contracts/{token}/summary` |
| `downloadDocument(token, version)` | `GET /api/contracts/{token}/document?v={version}`, salvo no cache do app; só com o documento `READY` |
| `findContractsOfLink(clientDriverToken)` | `GET /api/client-drivers/{token}/contracts` |

Os endpoints SHALL vir do `Environment` (R09).

#### Scenario: Parte lê o contrato

- **WHEN** o responsável do contrato chama `findContract`
- **THEN** o resultado é `Ok(Contract)` com status, partes, período, valores em centavos, itens e documento

#### Scenario: Não é parte

- **WHEN** o back responde 403
- **THEN** o resultado é `Err(ContractFailure.forbidden)`

#### Scenario: Contrato desconhecido

- **WHEN** o back responde 404
- **THEN** o resultado é `Err(ContractFailure.notFound)`

#### Scenario: Sem conexão

- **WHEN** a requisição falha sem resposta
- **THEN** o resultado é `Err(ContractFailure.network)`

#### Scenario: PDF ainda não pronto

- **WHEN** o `/document` responde 409 `contract.document.not_ready`
- **THEN** o resultado é `Err(ContractFailure.documentNotReady)`

#### Scenario: Outro conflito

- **WHEN** o `/document` responde 409 com outro `code`
- **THEN** o resultado é `Err(ContractFailure.unexpected)`

### Requirement: Modelo do contrato

`Contract` SHALL ter: `token`, `status` (`ContractStatus?`: anulável, para o status desconhecido), `clientName`, `driverName`, `vehicleToken` (anulável), `startsOn`, `endsOn`, `totalAmountCents`, `installments`, `installmentAmountCents`, `lastInstallmentAmountCents`, `dueDay`, `items` e `document` (anulável, para contratos criados pelo admin). `ContractItem` SHALL ter o `dependentToken` (o `client_vans` identifica o aluno por ele), os nomes do dependente e da escola, o endereço completo de embarque (rua, número, complemento, bairro, cidade, CEP) e os `ScheduleSlot`s reaproveitados de `core/domain/schedule/`. O dinheiro SHALL ser centavos inteiros, convertidos na fronteira do DTO.

#### Scenario: Valor com centavos

- **WHEN** o JSON tem `"totalAmount": 3600.00` e `"installmentAmount": 300.00`
- **THEN** o contrato tem `360000` e `30000` centavos

#### Scenario: Status desconhecido

- **WHEN** o status do JSON é um valor que o app não conhece
- **THEN** `ContractStatus.fromApi` devolve `null` e as telas mostram o rótulo genérico de situação

### Requirement: Estado do documento

`ContractDocumentInfo` SHALL ter `availability` (`ContractDocumentAvailability`: `pending`, `ready`, `failed`, `unknown`, lido do `status` do JSON; valor desconhecido → `unknown`), `templateVersion`, `pdfSha256` (anulável: o back só o manda em `READY`) e `generatedAt`. `readyVersion` SHALL devolver o `pdfSha256` só com `ready`, e `null` nos outros estados. Um `READY` sem `pdfSha256` SHALL ser lido como `unknown`. As telas SHALL tratar `unknown` como documento indisponível.

#### Scenario: PDF sendo gerado

- **WHEN** o JSON tem `"document": {"status": "PENDING", "pdfSha256": null, …}`
- **THEN** o documento tem `availability` `pending`, `pdfSha256` nulo e `readyVersion` nulo

#### Scenario: PDF pronto

- **WHEN** o JSON tem `"document": {"status": "READY", "pdfSha256": "abc…", …}`
- **THEN** o documento tem `availability` `ready` e `readyVersion` `"abc…"`

#### Scenario: Estado novo do back

- **WHEN** o `status` do documento é um valor que o app não conhece
- **THEN** o documento tem `availability` `unknown` e `readyVersion` nulo

#### Scenario: Contrato do admin

- **WHEN** o JSON tem `"document": null`
- **THEN** o contrato não tem documento, como antes

### Requirement: Modelo do resumo

`ContractSummary` SHALL ter a van (placa e modelo), os itens (nome do dependente, nome da escola, dias da semana), o período, os valores em centavos, `dueDay`, `enrollmentFeeCents` (anulável) e as cláusulas na ordem em que o back manda, cada uma com `ContractClauseKey` (`installments`, `latePayment`, `cancellation`, `adjustment`, `withdrawal`, `enrollmentFee`), `title` e `text`. Os textos das cláusulas SHALL aparecer como o back manda; o app SHALL NOT guardar uma cópia própria deles.

#### Scenario: Seis cláusulas

- **WHEN** o resumo tem as seis cláusulas
- **THEN** o modelo guarda as seis, na ordem do back, com títulos e textos

### Requirement: Download do PDF do contrato

`downloadDocument` SHALL salvar o PDF no cache do app com um nome derivado do token do contrato e do `pdfSha256`, e devolver `ContractPdf` com o caminho local e o nome do arquivo do `Content-Disposition`. Uma segunda chamada com a mesma versão SHALL reaproveitar o arquivo salvo, sem requisição. A versão SHALL ser o `readyVersion` do documento: nenhum PDF SHALL ser pedido nem guardado para um documento fora de `ready`.

#### Scenario: Mesma versão duas vezes

- **WHEN** o PDF da versão `abc` já foi baixado
- **THEN** a segunda chamada devolve o mesmo caminho e não faz requisição

### Requirement: Uma representação do contrato (R06a)

O `client_vans` SHALL ler os contratos do vínculo por `ContractRepository.findContractsOfLink` e SHALL NOT ler JSON de contrato nem manter o `ClientVanContract`. A regra de escolha dele (qual contrato representa a van) continua no `client_vans` e passa a trabalhar sobre `Contract`.

#### Scenario: Dados da tela de Vans iguais

- **WHEN** o responsável abre Vans com um vínculo que tem contrato `ACTIVE`
- **THEN** a tela mostra os mesmos dados de contrato de antes desta change

#### Scenario: Um leitor só

- **WHEN** alguém procura em `lib/` o código que lê `/client-drivers/{token}/contracts`
- **THEN** só o datasource do `contracts` faz isso
