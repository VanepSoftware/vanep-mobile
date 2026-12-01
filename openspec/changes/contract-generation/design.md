## Context

A motivação, o escopo e as dependências estão no `proposal.md`. Os requisitos estão nos specs desta change.

Estado atual do app que molda o desenho:

- **`negotiations`** é dono da solicitação e da proposta nas duas visões (`Proposal` com dinheiro em centavos, `NegotiationFailure`, `guardNegotiationCall`). `ClientNegotiationRemoteDataSource.acceptProposal(token)` faz o `POST` **sem corpo**. `negotiationFailureFrom` mapeia 404/409/422/400 e guarda só o `detail` do problema; o `code` é descartado, embora `readProblemCode` já exista em `lib/core/network/problem_detail.dart` e três módulos o usem.
- **`client_proposals`**: o aceite tem **duas entradas**. (1) O rodapé do detalhe: `confirmProposalAcceptance` e depois `ProposalDetailCubit.accept()` (`proposal_detail_page.dart:108`). (2) O "Aceitar" do cartão da proposta no chat: `openProposalAcceptance` (`app.dart:473`) → `confirmProposalAcceptance` → abre o detalhe com `acceptsOnOpen: true` → `ProposalDetailCubit.loadAndAccept()` (`proposal_detail_cubit.dart:85`). `ProposalAcceptedPage` mostra as próximas etapas e "Revisar e assinar contrato" abre "Em breve".
- **`driver_proposals`**: `ProposalComposerCubit` / `ProposalComposerPage` montam e enviam a proposta; a van vem das vans do motorista; a taxa de reserva é um `ComposerMoneyField` com o rótulo `proposalDetailEnrollmentFee`, chave compartilhada com o detalhe do responsável, sem nenhum texto de "abatida" (`proposal_composer_page.dart:401`); o segmento "Contratos" da aba Propostas é "Em breve".
- **`driver_documents`** já lê `GET /api/drivers/me/compliance` (`LoadMyCompliance`, `DriverCompliance`, `VehicleCompliance`, `RequirementStatus`, `ComplianceState` com `APPROVED`, `PENDING`, `REJECTED`, `EXPIRED`, `MISSING`) e tem um use case de download de arquivo. O `DocumentType` (`domain/value_objects/document_type.dart`) já é a identidade dos 7 requisitos, com `requirementApiName` e `fromRequirementApi`; `documentTypeLabel` (`document_labels.dart:24`) dá o nome, sem gênero.
- **`contract_readiness`** já diz o que falta ao responsável antes de um contrato (`FindContractReadiness`, gap `ADDRESS` do cliente, `Environment.contractReadinessEndpoint`).
- **`auth`**: o endereço pessoal tem `FindMyPersonalAddress` em `auth/domain/usecases/`; o formulário (`openPersonalAddressFormPage`) fica em `auth/presentation`, que `client_proposals` e `driver_proposals` não podem importar (R02): ele chega por callback montado no `app.dart`, como as ações de `ProposalDetailActions`.
- **`core/domain/schedule/`** tem `ScheduleSlot`, `RouteLeg`, `OperationShift` e `ClockTime`; `core/domain/weekday.dart` tem `Weekday.fromApi`, que já aceita `MONDAY`.
- **400**: `negotiationFailureFrom` transforma qualquer 400 em `NegotiationInvalidFailure`, sem `detail` nem `code`.
- **`client_vans`** lê `GET /api/client-drivers/{token}/contracts` por conta própria e monta `ClientVanContract` (status `String`, dinheiro `double?`): uma segunda representação do contrato, que esta change não pode triplicar (R06a).
- **`driver`**: `DriverIncompleteCard` lista 6 etapas neutras, com um `TODO(VAN-66)` para a conclusão por etapa.
- **Reaproveitáveis**: `VanepComingSoonPage`, `formatMoney`, os formatadores de período e data, `VanepSection`, as folhas e botões do `core/ui`, `FindContractReadiness`, `FindMyPersonalAddress`, `share_plus`, `path_provider`.
- Nenhum pacote de renderização de PDF. O fluxo de documentos do motorista abre PDF pelo `FileOpener` (`open_filex`), no visualizador do sistema.

Fatos do back em que o desenho se apoia (vanep-api-java, pilha `VAN-31/*`, PRs #363–#369):

- `ProposalResponseDTO` ganha `contractToken` (preenchido depois do aceite), `awaitingCredentials` (aceite segurado até a Vanep liberar uma credencial) e `pendingCredentials` (`[{requirement, inReview}]`, **`null` para o cliente**).
- `ProposalSummaryResponseDTO` (as listas) também traz `awaitingCredentials` e `pendingCredentials` (commit `[4/6]` da pilha do back).
- `ProposalAcceptRequestDTO { Boolean childDataConsent }`; sem ele, **400** `proposal.accept.consent_required` com `field: "childDataConsent"` (`ProposalService.ensureChildDataConsent`).
- Erros do aceite (`ApiProblemException`, o corpo tem `code` = chave da mensagem e `detail` = texto em pt-BR): 409 `proposal.accept.slot_taken`, 409 `proposal.accept.stale`, 409 `proposal.expired`, 422 `proposal.accept.client_address_required`, 409 `proposal.accept.driver_pending`. `stale` e `expired` saem com `code` pela fase 5 da pilha VAN-31 do back (`01300cb5`, vanep-api-java#368), não pela #355 (VAN-89); antes disso saíam como `ResponseStatusException`, sem `code`.
- Erros do envio: 422 `proposal.driver_address_required`; 422 `proposal.credentials.invalid` com a propriedade `failedCredentials: ["VEHICLE_INSPECTION", "CRIMINAL_RECORD", …]` (os 7 nomes de `CredentialRequirement` do back: `DRIVER_LICENSE`, `SCHOOL_DRIVER_COURSE`, `CRIMINAL_RECORD`, `VEHICLE_REGISTRATION`, `VEHICLE_INSPECTION`, `SCHOOL_VEHICLE_AUTHORIZATION`, `MUNICIPAL_AUTHORIZATION`, os mesmos do `requirementApiName` do app).
- `GET /api/contracts/{token}` (parte do contrato ou admin): `ContractResponseDTO` com `status` (`AWAITING_SIGNATURES`, `SIGNED`, `ACTIVE`, `SUSPENDED`, `ENDED`, `TERMINATED`, `CANCELLED`, `SUPERSEDED`), nomes das duas partes, `vehicleToken`, período, `totalAmount`, `installments`, `installmentAmount`, `lastInstallmentAmount`, `dueDay`, `items[]` (nomes do dependente e da escola, endereço completo de embarque, `slots[] {weekday, leg, shift, pickupTime}`) e `document {status, templateType, templateVersion, pdfSha256, generatedAt}`. `status` é `PENDING`, `READY` ou `FAILED`; `pdfSha256` só vem preenchido em `READY`; `generatedAt` é o instante do aceite. Contrato criado pelo admin tem `document: null`.
- O aceite (`POST …/accept`) continua síncrono, com a mesma resposta (`contractToken` incluso) e os mesmos erros: grava o contrato, os itens e a foto dos termos, mas **não** gera o PDF. Um job gera o PDF logo depois, em geral em 1 a 2 s. `READY` é final; `FAILED` pode virar `READY` (replay automático ou a equipe gera de novo pelo admin, VAN-125).
- `GET /api/contracts/{token}/summary` (200 em qualquer estado do documento, vem da foto dos termos): `driverName`, `vehicle {plate, model}`, `items[] {dependentName, schoolName, weekdays}`, período, valores, `dueDay`, `enrollmentFee`, `clauses[] {key, title, text}` com `key` em `INSTALLMENTS`, `LATE_PAYMENT`, `CANCELLATION`, `ADJUSTMENT`, `WITHDRAWAL`, `ENROLLMENT_FEE` (textos em pt-BR, vindos do back).
- `GET /api/contracts/{token}/document[?v=]`: os bytes do PDF, com o nome do arquivo no `Content-Disposition`; 409 `contract.document.not_ready` em `PENDING` ou `FAILED`; 404 `contract.document.not_found` sem documento.
- Push `CONTRACT_DOCUMENT_READY` ao responsável, só quando o PDF atrasou (ficou `READY` depois de um `FAILED` ou mais de 60 s depois do aceite), com título e corpo montados no back ("Seu contrato está pronto" / "Revise e assine o contrato com {motorista}.") e o `contractToken` nos dados. No caso normal não há push. O `PROPOSAL_ACCEPTED` ao motorista não muda.
- Nenhum endpoint assina, recusa ou lista os contratos de uma das partes.

## Goals / Non-Goals

**Goals:**

- Um dono para cada fato (R06a): o `contracts` é dono do contrato; o `negotiations` é dono da proposta e do significado de cada recusa do aceite e do envio; as telas só leem e despacham.
- Cada fase compila, passa no lint e nos testes sozinha.

**Non-Goals:**

- Assinatura, recusa, prazos, cronograma de parcelas, comissão.
- Reimplementar regra do back. O app mostra o que o back diz; a única derivação no app é a elegibilidade da van no montar proposta (D6), que é só de exibição — o 422 do back continua mandando.

## Decisions

### D1. Um módulo `contracts` é dono do contrato

`lib/modules/contracts/` guarda:

- **Entidades** (abstratas): `Contract` (token, status, nomes do cliente e do motorista, `vehicleToken`, período, valores em centavos, `dueDay`, itens, documento), `ContractItem` (nomes do dependente e da escola, endereço de embarque, slots), `ContractDocumentInfo` (estado, versão do modelo, `pdfSha256` anulável, `generatedAt`; D17), `ContractSummary` (van, itens, valores, taxa de reserva, cláusulas), `ContractClause` (chave, título, texto).
- **Value objects**: `ContractStatus` (`fromApi`, valor desconhecido → `null`), `ContractClauseKey`, `ContractDocumentAvailability` (D17), `ContractPdf` (caminho local + nome do arquivo).
- **Contrato**: `ContractRepository` com `findContract(token)`, `findSummary(token)`, `downloadDocument(token, version)` e `findContractsOfLink(clientDriverToken)` (para o `client_vans`, D11). `ContractFailure` (`network`, `notFound`, `forbidden`, `documentNotReady`, `unexpected`).
- `ScheduleSlot`, `RouteLeg`, `OperationShift` e `ClockTime` (de `lib/core/domain/schedule/`) e `Weekday` (de `lib/core/domain/weekday.dart`, que já lê `MONDAY`…) são **reaproveitados** — o slot do contrato tem a mesma forma do slot da proposta.

*Alternativa considerada:* o contrato dentro do `negotiations`. Rejeitada: o contrato vive além da negociação (rota, pagamentos, fases 5 a 9 do ciclo de vida) e o `client_vans` lê o contrato sem negociação nenhuma.

### D2. Dinheiro em centavos, datas como no `negotiations`

Os DTOs convertem os números `BigDecimal` do JSON em centavos inteiros na fronteira, como o `negotiations` (D3 da `service-request-proposal`). Nenhum dinheiro em `double` no domínio.

### D3. Recusas tipadas pelo `code` do problema

`NegotiationConflictFailure`, `NegotiationRejectedFailure` e `NegotiationInvalidFailure` ganham `code` (lido com o `readProblemCode` que já existe); as duas primeiras mantêm o `detail`. O 400 precisa do `code` porque o `consent_required` chega como 400. O domínio ganha dois value objects com `fromCode`:

| `AcceptRejection` | code |
|---|---|
| `slotTaken` | `proposal.accept.slot_taken` |
| `stale` | `proposal.accept.stale` |
| `expired` | `proposal.expired` |
| `clientAddressRequired` | `proposal.accept.client_address_required` |
| `driverPending` | `proposal.accept.driver_pending` |
| `consentRequired` | `proposal.accept.consent_required` (400) |
| `null` (desconhecido) | qualquer outro → o tratamento genérico de hoje, com o `detail` |

| `SendRejection` | code |
|---|---|
| `SendDriverAddressRequired` | `proposal.driver_address_required` |
| `SendCredentialsInvalid(List<DocumentType>)` | `proposal.credentials.invalid` + `failedCredentials` |
| `null` (desconhecido) | tratamento genérico com o `detail` |

O mapeamento fica num lugar só, em `negotiations/domain/value_objects/`; as telas decidem pelo value object, nunca por string. O texto de cada folha vem do ARB (o texto do canvas), não do `detail` do back, porque o texto do canvas é específico da tela ("Pedro já possui…").

*Nota:* a PR aberta #207 (VAN-89) cria um `ApiProblem` compartilhado em `core/network`. Por decisão do dono, esta change parte da `main`; quando a #207 entrar, a leitura do `code` passa para o `ApiProblem` e os value objects ficam como estão (Riscos).

### D4. O aceite exige um consentimento explícito

`AcceptProposal.call(token, {required ChildDataConsent consent})`. `ChildDataConsent` é um value object que só existe concedido; o datasource manda `{"childDataConsent": true}`. A folha de consentimento guarda o estado da caixa num `AcceptConsentCubit` pequeno (uma fonte só para "pode confirmar"); `ProposalDetailCubit.accept` recebe o consentimento.

As **duas entradas** do aceite passam pela folha. O rodapé do detalhe abre a folha no lugar do `confirmProposalAcceptance`. O "Aceitar" do cartão do chat (`openProposalAcceptance`) abre o detalhe com a folha aberta por cima, em vez de confirmar e aceitar sozinho; `confirmProposalAcceptance`, `acceptsOnOpen` e `ProposalDetailCubit.loadAndAccept` saem (R43). Se mesmo assim o back responder `consentRequired`, a folha abre de novo com a caixa desmarcada.

### D4a. Endereço checado antes, 422 tratado mesmo assim

Decisão do dono: o app checa antes e trata o erro do back.

- **Responsável:** antes de abrir a folha de consentimento, o `ProposalDetailCubit` consulta o `FindContractReadiness` (módulo `contract_readiness`, que já existe). Com o gap `ADDRESS` do cliente, abre direto a folha "Endereço obrigatório", sem passar pelo consentimento. O 422 `client_address_required` abre a mesma folha.
- **Motorista:** o montar proposta consulta o `FindMyPersonalAddress` (`auth/domain/usecases/`) ao abrir e ao voltar do formulário. Sem endereço, mostra o aviso da 8d e desabilita o envio. O 422 `driver_address_required` mostra o mesmo aviso.
- **Formulário de endereço:** `client_proposals` e `driver_proposals` não importam o `auth/presentation` (R02). O `app.dart` passa um callback `openPersonalAddress` nas ações dessas telas (como em `ProposalDetailActions`), que chama o `openPersonalAddressFormPage`.

### D5. Aguardando liberação no responsável, credenciais pendentes no motorista

`Proposal.awaitingCredentials` liga o aviso da 1b e desabilita "Aceitar". `Proposal.pendingCredentials` (`List<PendingCredential>` com `DocumentType` e `inReview`) só é lido nas visões do motorista e é `null` para o cliente — a entidade mantém o campo anulável em vez de inventar uma lista vazia. `ProposalSummary` ganha os mesmos dois campos (as listas do back já os mandam).

**Uma identidade de requisito só (R06a, decisão do dono):** o `DocumentType` (com o `DocumentKind` do mesmo arquivo), que já tem `requirementApiName` e `fromRequirementApi` para os 7 requisitos, sai de `driver_documents/domain/value_objects/` e vai para `lib/core/domain/document_type.dart`, porque `negotiations`, `driver_proposals` e `driver_documents` passam a usar. Nenhum enum novo. O `documentTypeLabel` (`driver_documents/presentation/formatters/document_labels.dart`) vai para `lib/core/formatters/`, pelo mesmo motivo. O `driver_documents` só troca imports.

**Concordância de gênero:** "Vistoria vencida", "CRLV recusado", "Certidão recusada" precisam de gênero, que o `documentTypeLabel` não tem. Os textos de "<documento> <situação>" saem de mensagens do ARB com `select` pelo tipo de documento (uma por situação: vencido/a, recusado/a, pendente, em análise), no mesmo `core/formatters/`.

### D6. A elegibilidade da van no montar proposta vem do compliance do motorista

O montar proposta carrega `LoadMyCompliance` (use case de domínio do `driver_documents`) junto com as vans. Uma função pura `offerEligibilityOf(VehicleCompliance, driverRequirements)` devolve:

- `blocked(reasons)` quando uma credencial obrigatória do motorista ou da van está `MISSING`, `REJECTED` ou `EXPIRED` **e** não tem envio pendente (depende do motorista);
- `awaitingReview(reasons)` quando o que falta tem um envio `PENDING` (depende da Vanep);
- `eligible` nos outros casos.

Vans `blocked` aparecem desativadas com o primeiro motivo ("Vistoria vencida") e "Resolver" (abre Documentos). Se a van escolhida está `awaitingReview`, ou as credenciais do próprio motorista estão, aparece o aviso da 7c. Se mesmo assim o envio voltar `SendCredentialsInvalid`, a folha da 7b lista os códigos que o back mandou — quem decide é o back.

### D7. Detalhe do contrato = contrato + resumo, quando houver documento

O `ContractDetailCubit` carrega `findContract` e, só se o contrato tem `document` (em qualquer estado: o resumo vem da foto dos termos, não do PDF), `findSummary` (o back responde 404 `contract.document.not_found` sem documento: contratos antigos e os criados pelo admin). Sem resumo, a tela abre sem as linhas Van e Taxa de reserva e sem "Cláusulas em destaque". O cubit expõe uma `ContractDetailView` montada por um mapeador puro (placa e modelo da van pelo resumo; a tabela de dias e horários de cada aluno pelos slots do item, uma linha por dia e uma coluna por trecho, igual para dias iguais ou diferentes; o endereço de embarque pelo item; partes pelos nomes; ações por lado e por status). A mesma página atende os dois lados com um `ContractViewer` (`client` / `driver`), porque as telas 3 e 9 do canvas têm o mesmo layout, com linha de situação e ações diferentes.

### D8. Linha de situação no lugar do card azul

O canvas tira o card azul de status: a situação é uma linha. `AWAITING_SIGNATURES` fica "Aguardando sua assinatura" (responsável) ou "Aguardando <primeiro nome> assinar" (motorista), só com o documento `ready` ou sem documento (D17). Sem contagem de horas (a assinatura é a VAN-32). Os outros status usam o rótulo de um formatador só (`contractStatusLabel`).

### D9. Revisão no app com o `pdfrx`

- O `ContractDocumentCubit` só é criado com o documento `READY` (D17) e baixa o PDF uma vez por `pdfSha256` para o cache do app (`path_provider`), com `?v=<pdfSha256>`, para o cache HTTP nunca servir um arquivo velho, e expõe `loading` / `ready(ContractPdf)` / `failure`.
- `VanepPdfView` em `lib/core/ui/` encapsula o `pdfrx` e informa a página atual e o total de páginas. É o único arquivo que importa o `pdfrx`. O PDF do contrato usa a `VanepPdfView` dentro das próprias páginas, `ContractPdfPage` e `ContractReviewPage`, e não a `VanepPdfViewerPage`, porque cada uma tem o seu rodapé (ações ou a caixa).
- **Revisão (3b/3c)**: a caixa "Li e concordo… cláusulas em destaque" fica desabilitada até a última página ter aparecido pelo menos uma vez; "Assinar contrato" só habilita com a caixa marcada e abre a `VanepComingSoonPage`. O link "cláusulas em destaque" abre a 3a. A regra da caixa fica num `ContractReviewCubit`.
- **Visualizador (4a–4c)**: a mesma visualização sem a caixa, com "Compartilhar" (`FileSharer` em `core/share`, sobre o `share_plus`) e "Baixar" (`FileSaver` em `core/media`, que salva pelo diálogo do sistema com o `FilePicker.saveFile`, para a cópia ficar fora do app; o download do `driver_documents` só guarda no cache).
- **Contrato sem documento** (criado pelo admin, `document` nulo): sem `pdfSha256` para baixar, o detalhe não mostra "Contrato em PDF" nem "Revisar e assinar"/"Recusar contrato". O documento que ainda não está `READY` segue o D17.

*Alternativa considerada:* `flutter_pdfview` (visualização nativa). Rejeitada pelo dono em favor do `pdfrx`. *Alternativa considerada:* abrir no visualizador do sistema com o `open_filex`. Rejeitada: ele não diz se a pessoa chegou à última página.

### D10. Em breve

"Revisar e assinar" abre a revisão (3b). Dentro dela, "Assinar contrato" abre a `VanepComingSoonPage`. "Recusar contrato" abre a `VanepComingSoonPage`. Nada mais fica em "Em breve".

### D11. O `client_vans` lê os contratos pelo `contracts`

O `ClientVansRemoteDataSource` para de chamar o endpoint de contratos e de ler JSON. O `client_vans` pega os contratos do vínculo por `ContractRepository.findContractsOfLink` e guarda só a sua regra de escolha (qual contrato representa a van). `ClientVanContract` é apagado; quem o usava passa a ler `Contract`. Os dados mostrados nas telas de Vans não mudam. A navegação muda na fase do detalhe do contrato (D12): a linha "Contrato" do detalhe da van passa a abrir o detalhe novo, e a folha antiga (`_showContractSheet` em `client_van_detail_page.dart`) sai (decisão do dono, R06/R10a).

### D12. Entradas

| De | Para |
|---|---|
| Responsável · "Proposta aceita" · "Ver contrato" | Detalhe do contrato (3) do `acceptedProposal.contractToken`, em geral ainda com o documento `PENDING` (D17) |
| Responsável · detalhe de uma proposta `ACCEPTED` com `contractToken` | "Ver contrato" → detalhe do contrato (3) |
| Responsável · Vans · detalhe da van · linha "Contrato" (também quando se chega à van pelo detalhe do dependente) | Detalhe do contrato (3) do contrato escolhido para a van; a folha antiga sai |
| Motorista · proposta `ACCEPTED` com `contractToken` | "Ver contrato" → detalhe do contrato (9) |
| Detalhe do contrato · "Cláusulas em destaque" | Cláusulas (3a) |
| Detalhe do contrato · "Contrato em PDF" (documento `READY`) | Visualizador (4a–4c) |
| Detalhe do contrato · "Revisar e assinar" (responsável, `AWAITING_SIGNATURES`, documento `READY`) | Revisão (3b/3c) |

Todas as entradas passam por uma função só no `app.dart`, `openContract(context, token, viewer: client | driver)`, com as mesmas ações de cláusulas, PDF e revisão para os dois lados; o lado do motorista nunca mostra as de assinatura.

### D13. Card de cadastro do motorista em 4 etapas

O `DriverIncompleteCard` mostra 4 etapas numeradas — Seus dados, Sua van, Documentos, Áreas de atendimento — no lugar das 6. Na fase 10 elas ficaram neutras; a fase 11 (D16) liga a conclusão de cada uma.

### D14. Branches e fases

Chave do Genwork **VAN-31** (decisão do dono). A pilha é uma fila (decisão do dono): a base, criada da `main`, é a branch da spec `feat/VAN-31-spec-contract-generation`, só com esta change; em cima dela, uma branch por fase, `feat/VAN-31-m<n>-<slug>` (R12: prefixo `feat/`; o `m` separa da pilha do back, `VAN-31/<n>-…`), cada uma nascida da anterior, sem paralelismo. Mudança de texto da spec durante a implementação vai para a branch da spec, e a pilha é rebaseada em cima dela. A pilha inteira entra na `main` de uma vez, junto com a pilha do back. O plano está no `tasks.md`.

### D15. Um visualizador de PDF no app, também para os documentos do motorista

`VanepPdfView` / `VanepPdfViewerPage` (D9) substituem o visualizador do sistema em todo o app (o contrato usa a `VanepPdfView` nas próprias páginas, D9). A change `driver-documents` escolheu o `open_filex` (D10 dela) só para não ter biblioteca de PDF — o scanner já dá as imagens das páginas para a prévia; nenhum outro motivo está registrado. Com o `pdfrx` no app, manter dois jeitos de abrir PDF fere a R06 e a R10b. Os dois pontos de uso ("Abrir PDF" na conferência do envio M5 e "Ver arquivo" pelo `DocumentFileCubit`) passam a abrir a `VanepPdfViewerPage`; `FileOpener`, `SystemFileOpener` e `open_filex` saem quando ninguém mais usar. Essa fase não depende das fases de contrato e pode ir para produção sozinha.

### D16. Cadastro do motorista ligado ao back (fase 11)

O `GET /api/drivers/me/onboarding`, que a Início já chamava só pelo `approvalStatus`, traz `profileStep`, `vehicleStep`, `cnhStep` e `documentsStep` com `completed` e o que falta, além de `canSubmit` e `submittedAt`. O "endpoint que faltava" do TODO(VAN-66) já existe. O card passa a ter checks, a etapa atual marcada, linha de apoio, contagem e barra; o app não lê o `canSubmit`, porque o card só aparece nos estados em que o back aceita o envio e o próprio envio é validado pelo back; Documentos junta `cnhStep` e `documentsStep`, como no 8c.

- **Áreas de atendimento** não é etapa do back (a cidade do `profileStep` aceita o endereço ou uma área). A Início lê `GET /me/service-areas` só fora do aprovado. O app exige uma área antes do envio, mais que o back, porque sem área o motorista não aparece na busca. A falha ao ler deixa a etapa pendente, sem derrubar a Início.
- **Envio**: ninguém chamava o `POST /me/submit-onboarding`, então o motorista nunca saía do cadastro pelo app. O card ganha "Enviar para análise"; o cubit recarrega, confere as etapas e envia. A recusa do back (400/422) mostra o `detail` dele; outra falha, uma mensagem do app.
- **Pendentes de Documentos**: a CNH, os pessoais que faltam (`missingDriverTypes`) e os da van mais perto de completa (o back pede uma van completa). Sai "N pendentes", e não "N de 6", para não copiar no app quantos documentos o back exige.
- **Preço base**: o cadastro no app já exige o preço, então esse item quase nunca falta; se faltar, a etapa abre Dados pessoais, e o preço ainda é "Em breve" em Dados profissionais. Risco aceito.
- **Reprovado**: com etapa pendente, "Corrigir e reenviar" abre a etapa; sem nenhuma, vira "Reenviar para análise" (o back aceita reenviar do `REJECTED`).
- **M0**: a folha reaproveita o `VanepMenuCard` e o aviso de pendência de Dados profissionais (o resumo e o texto foram para o módulo `driver_documents`). Um `DriverComplianceCubit` só serve a folha e a lista aberta por ela, e é fechado na volta.
- **Navegação**: a `LinkedDriverHomeNavigation` estende a navegação "Em breve" e só troca Documentos e as etapas; o `DriverShell` a monta com os destinos do `app.dart` e recarrega a Início na volta. `correctAndResubmit` sai da interface, trocado por `openRegistrationStep`.
- **Visual do card** (pedido do dono): as bolinhas das etapas ficam ligadas por um traço, como uma linha do tempo; o trecho que sai de uma etapa concluída fica aceso. O fundo azul de todos os perfis segue o `.navy` do canvas (`radial-gradient(120% 90% at 100% 0%, rgba(90,160,255,.26) 0%, transparente 55%)` sobre `#022856`), numa só `vanepBrandSurfaceDecoration` no `core/ui`, usada pelo card do motorista, pelos cards de primeiros passos e van ao vivo do responsável e pelo resumo da Central da van. Saem o radial sólido do motorista, o `brandCardGradient` linear do responsável e o `vanSummarySheen`.
- **Um card de etapas para os dois perfis** (pedido do dono): o card de cadastro do motorista virou o `VanepStepsCard` do `core/ui`, e os primeiros passos do responsável passam a usá-lo, com "Continuar" no lugar de "Adicionar meu endereço"/"Cadastrar dependente" e sem a frase de introdução. Os dados do responsável já eram reais (endereço e dependentes); só mudam estrutura e visual. As chaves de acessibilidade viram `vanepStepDone`/`vanepStepCurrent`.
- **Card "Falta dizer onde você atende"** sai do `DriverShell` (decisão do dono): a etapa 4 cobre o cadastro, e o aprovado sem área fica sem lembrete.

### D17. O PDF do contrato fica pronto depois do aceite

Decisão do dono no back (2026-11-29): o aceite grava o contrato e a foto dos termos, e um job gera o PDF logo depois. O app passa a decidir pelo **estado do documento**, e não mais só por `document != null`. Canvas: linha "Estudo · Documento do contrato gerando ou com falha (VAN-31)" do Responsável (`resp-estudo-ct-5a-documento-gerando`, `-5b-documento-demorando`, `-5c-documento-falhou`, `-5d-proposta-aceita`) e, no Motorista, `moto-estudo-ct-9a-documento-gerando` e `-9b-documento-falhou`, depois do 9.

**Domínio (fase 4).** `ContractDocumentInfo` ganha `availability` (`ContractDocumentAvailability { pending, ready, failed, unknown }`, com `fromApi`; valor que o app não conhece → `unknown`) e `pdfSha256` vira `String?`. O nome evita o `ContractDocumentStatus { initial, loading, ready, failed }` do `ContractDocumentCubit`, que é o estado do download do PDF e continua com esse nome (nada muda na fase 8 por causa do nome). `ContractDocumentInfo.readyVersion` devolve o `pdfSha256` só quando o documento está `ready`; nenhuma tela lê o `pdfSha256` direto. `ContractFailure` ganha `documentNotReady`.

**Dados (fase 5).** O DTO lê `status`; um `READY` sem `pdfSha256` é lido como `unknown` (o back não manda isso; o app só não quer um "pronto" sem versão para baixar). O repositório mapeia o 409 `contract.document.not_ready` do `/document` para `documentNotReady`; outro 409 continua `unexpected`. Como o `/document` é pedido em bytes (`ResponseType.bytes`), o corpo do erro também chega em bytes; `readProblemCode` (e os outros leitores de `problem_detail.dart`) decodifica UTF-8 + JSON antes de ler o `code`, e um corpo que não é JSON vira `''`. O cache do PDF (token + `pdfSha256`) só existe para `READY`, porque só ele tem versão.

**O que cada estado mostra:**

| `document` | Responsável (`AWAITING_SIGNATURES`) | Motorista |
|---|---|---|
| `null` (admin) | como antes: sem PDF, sem cláusulas, sem rodapé | como antes |
| `ready` | como antes | como antes |
| `pending` (com consultas) | aviso azul com spinner, "Gerando o documento do contrato"; rodapé só com o botão cinza desabilitado "Gerando documento…" com spinner; "Contrato em PDF" desabilitada, "Gerando…"; cláusulas liberadas (5a) | aviso azul com spinner, "Gerando o documento" — "O responsável assina primeiro, depois você."; "Contrato completo em PDF" desabilitada, "Gerando…" (9a) |
| `pending` (consultas esgotadas: "demorando") | aviso azul com relógio, "Está demorando mais que o normal", com o botão "Atualizar" dentro dele; rodapé, PDF e cláusulas como em `pending` (5b) | o mesmo aviso de `pending`, com "Atualizar" |
| `failed` e `unknown` | aviso âmbar com ícone de documento, "O documento ainda não está pronto"; rodapé só com o botão cinza desabilitado "Documento indisponível", sem spinner; "Contrato em PDF" desabilitada, "Indisponível no momento"; cláusulas liberadas (5c) | aviso âmbar, "O documento ainda não está pronto"; "Contrato completo em PDF" desabilitada, "Indisponível no momento" (9b) |

- **"Recusar contrato" só com `ready`** (decisão desta change): fora de `ready` o rodapé tem só o botão desabilitado, como o pedido do back descreve. A família não recusa um contrato que ainda não conseguiu ler; a recusa de verdade é da VAN-32.
- **`unknown` como `failed`**, sem consulta automática: um estado futuro do back não deve liberar revisão nem ficar consultando para sempre. O texto de `failed` não culpa ninguém e diz que a Vanep avisa.
- **Linha de situação só com `ready`** (decisão do dono, 2026-11-30): sem o PDF ninguém consegue assinar, então não faz sentido dizer que o contrato aguarda a assinatura de alguém. Em `AWAITING_SIGNATURES` com o documento fora de `ready` (`pending`, "demorando", `failed`, `unknown`), o topo do detalhe tem só o aviso do documento: o responsável não vê o card "Aguardando sua assinatura · Em seguida, o motorista assina." (nem a contagem de horas, quando a VAN-32 a trouxer), e o motorista não vê "Aguardando <primeiro nome> assinar". O aviso do motorista em `pending` continua com "O responsável assina primeiro, depois você.", porque explica a ordem que vem depois, sem dizer que alguém já pode assinar. Com `ready`, e no contrato do admin (sem documento), a linha fica como antes. O mapeador decide (`statusLine` nulo), não a página.
- **Outros status do contrato** (`SIGNED`, `ACTIVE`…) não têm aviso de documento: o back só os alcança com o PDF pronto, e as linhas de PDF seguem a mesma regra de `ready`.
- O mapeador puro (`buildContractDetailView`) troca `showsSignActions`/`hasDocument` por um `ContractDocumentView` (`none`, `ready`, `generating`, `slow`, `unavailable`) que a página lê; a página não olha o `availability`.

**Consulta automática (fase 7).** O `ContractDetailCubit` é o dono da consulta, para os dois lados:

- Com `pending`, recarrega só o `GET` do contrato 1, 2, 3, 5, 8 e 13 s depois (cada espera conta a partir da resposta anterior; ~32 s no total). O resumo não é pedido de novo: vem da foto dos termos e não muda com o PDF. O recarregamento é silencioso (a página não volta para "carregando"; uma falha de rede no meio só conta como tentativa).
- Para ao sair da tela (`close`), ao receber `ready`, `failed` ou `unknown`. Esgotadas as seis, o estado vira "demorando".
- Só com o app em primeiro plano: a página observa o ciclo de vida do app e avisa o cubit (`pause`/`resume`). Em segundo plano a espera em curso é cancelada. Ao voltar, com o documento fora de `ready`, o cubit recarrega uma vez; se continuar `pending`, a sequência segue de onde parou (se já tinha esgotado, continua "demorando").
- "Puxar para atualizar" (o detalhe ganha o `RefreshIndicator`) e o "Atualizar" do aviso fazem um recarregamento a qualquer momento, em qualquer estado, sem reiniciar a sequência. `failed` não tem consulta automática; só o puxar para atualizar e a volta ao primeiro plano.
- As esperas vêm de uma lista injetável no cubit, para os testes rodarem com `fake_async`.

**409 no `/document` (fase 8).** Com o documento `ready` o 409 não deveria acontecer (`READY` é final), mas uma tela velha pode pedir. O `ContractDocumentCubit` ganha o estado `notReady` para `documentNotReady`: a revisão e o visualizador fecham e devolvem esse resultado ao detalhe, que recarrega o contrato e mostra o aviso do estado que vier. O erro de conexão do PDF (4a–4c) fica só para falha de rede ou de download.

**"Proposta aceita" (fase 7, 5d).** O subtítulo diz "Estamos preparando o seu contrato."; nas próximas etapas entra, entre o aceite e "Sua assinatura", a etapa atual "Documento do contrato" ("Leva só alguns segundos") com spinner e "Gerando"; o botão principal vira "Ver contrato" (no lugar de "Revisar e assinar contrato", que prometia uma revisão que pode não estar pronta); "Assinar depois" fica. A página acompanha o contrato com o mesmo `ContractDetailCubit` do detalhe (consulta automática, pausa em segundo plano), ligado no `app.dart`; o `client_proposals` só recebe um `AcceptedDocumentStep` (`generating`, `slow`, `ready`, `unavailable`) e não importa o `contracts`. Com `READY` a etapa fica concluída ("Pronto"), "Sua assinatura" vira a atual e o subtítulo diz "Seu contrato está pronto para revisar e assinar."; consulta esgotada ou contrato ilegível → "Está demorando…"; `FAILED`/desconhecido → o texto da equipe Vanep; nesses dois o spinner some. Enquanto o detalhe está por cima, a página pausa a consulta e lê de novo ao voltar, para não haver duas consultas ao mesmo contrato. (Antes a etapa era fixa, e o spinner ficava girando mesmo com o PDF pronto — achado no aparelho em 2026-11-30.) O detalhe abre quase sempre em `pending`.

**Sem prazo de assinatura antes do PDF** (decisão do dono, 2026-11-30): o prazo de 48 h da assinatura conta a partir do documento `READY`, não do aceite, e é da VAN-32 (fase 4, `contract-signature`). Com o documento `PENDING` ou `FAILED`, nenhuma tela desta change mostra prazo nem "Faltam …", e o contrato não expira por falta de assinatura. Em "Proposta aceita", a etapa "Sua assinatura" aparece só com o rótulo. O app já não mostrava prazo nessa tela; o único "Faltam {n}h" de assinatura é o do "Precisa de você" da Início, que ainda vem do cenário (`signBy` fixo, não da API) e segue a regra da Início acima quando for ligado a dados reais.

**Push `CONTRACT_DOCUMENT_READY`.** O app não tem lista de notificações: o push aparece pelo sistema (em segundo plano) ou pela `LocalNotificationDisplay` (em primeiro plano), com o título e o corpo do back, como qualquer push. `pushNavigationTargetFrom` não conhece o tipo e devolve `null`, então tocar só abre o app (a navegação é a VAN-100). Nenhum código muda; a fase 7 leva um teste que garante que `CONTRACT_DOCUMENT_READY` não cai no alvo `contract`.

**Início, "Precisa de você".** Quando o `ContractToSignItem` for ligado a dados reais (hoje vem do cenário), "Assinar contrato" só aparece com o documento `ready`. Nenhuma tarefa nesta change.

**Aviso e botão no `core/ui` (fase 7).** Dois tons, como nas pranchetas: **azul de informação** para o que está andando (`pending` e "demorando"), porque gerar é o caminho normal e dura 1 a 2 s, e em âmbar pareceria problema; **âmbar** só para `failed`/`unknown`, que pedem atenção.

- O `core/ui` não tem aviso informativo; o `VanepNoticeBanner` é só o amarelo. Ele ganha um `tone` (`attention`, o padrão, igual ao de hoje; `info`), um `leading` opcional (o spinner no lugar do ícone) e uma ação visível opcional (`actionLabel` + `onAction`: botão de contorno no tom do aviso, com ícone, dentro dele, como o "Atualizar" da 5b). Os usos de hoje não mudam. Nenhum aviso novo fora do `core/ui` (R10a).
- O `VanepPalette` ganha os tokens do tom de informação, no claro com as cores do canvas (fundo `#EEF5FD`, borda `#C9DDF5`, título `#0A3F7A`, texto `#3B5470`, spinner `#0B6BD3`, o `action` de hoje) e no escuro derivados dos `action*` do tema escuro, conferidos no aparelho. O âmbar é o `warning*` que já existe (`#FBF0DA`, `#F1DDB3`, `#5C3D00`).
- O rodapé fora de `ready` é um botão cinza desabilitado (fundo `#E7EBEF`, texto `#5A6878`), com spinner em `pending` e sem spinner em `failed`. O desabilitado de hoje do `VanepPrimaryButton` (o azul esmaecido) não muda nas outras telas: o botão ganha um `leading` opcional e um estilo desabilitado neutro opcional, com tokens no palette (claro e escuro).
- O cabeçalho do detalhe do motorista no app não tem o ícone de PDF que a 9a desabilita (o Estudo 9 foi feito só com a linha "Contrato completo em PDF"); nada muda ali.

**Textos (pt / en):**

| Onde | pt | en |
|---|---|---|
| Aviso, gerando (resp.) | "Gerando o documento do contrato" — "Leva só alguns segundos. Enquanto isso, você já pode ler as cláusulas em destaque." | "Generating the contract document" — "It only takes a few seconds. Meanwhile, you can already read the highlighted clauses." |
| Aviso, demorando (resp.) | "Está demorando mais que o normal" — "Pode continuar usando o app. Avisamos você quando o contrato estiver pronto para revisar." | "This is taking longer than usual" — "You can keep using the app. We'll let you know when the contract is ready to review." |
| Ação do aviso | "Atualizar" | "Refresh" |
| Aviso, falhou (resp.) | "O documento ainda não está pronto" — "Houve um problema com o PDF e a equipe Vanep já está resolvendo. O combinado não muda. Avisamos quando estiver pronto." | "The document isn't ready yet" — "There was a problem with the PDF and the Vanep team is already on it. What was agreed doesn't change. We'll let you know when it's ready." |
| Rodapé (resp.) | "Gerando documento…" / "Documento indisponível" | "Generating document…" / "Document unavailable" |
| Linha do PDF (os dois lados) | "Gerando…" / "Indisponível no momento" | "Generating…" / "Unavailable right now" |
| Aviso, gerando e demorando (mot.) | "Gerando o documento" — "O responsável assina primeiro, depois você." | "Generating the document" — "The guardian signs first, then you." |
| Aviso, falhou (mot.) | "O documento ainda não está pronto" — "O documento está com a equipe Vanep. Nada muda no que foi combinado." | "The document isn't ready yet" — "The Vanep team is handling the document. Nothing changes in what was agreed." |
| "Proposta aceita" | "Estamos preparando o seu contrato." / "Ver contrato" | "We're preparing your contract." / "View contract" |
| Etapa de "Proposta aceita" | "Documento do contrato" — "Leva só alguns segundos" · "Gerando" | "Contract document" — "It only takes a few seconds" · "Generating" |

## Risks / Trade-offs

- **Conflito com PRs abertas** — a #207/#208 (VAN-89) reescreve o `negotiation_call_guard.dart` e o `core/network`; a #210 (VAN-116) reescreve `proposal_composer_*` e `driver_proposal_page.dart`. Partir da `main` (decisão do dono) significa que quem entrar depois faz o rebase. Mitigação: as fases 1, 2 e 3 mexem nesses arquivos em commits pequenos e isolados; as recusas tipadas (D3) não dependem de como o `code` é lido.
- **Back não publicado** — o contrato da API ainda pode mudar. Mitigação: os testes de DTO usam JSON copiado do back local; qualquer mudança lá é um ajuste num DTO.
- **Elegibilidade no app divergir da regra do back (D6)** — Mitigação: é só exibição; quem decide é o 422. Sugestão para o back: um campo `offerable` por van no `/drivers/me/compliance` eliminaria a derivação.
- **O `pdfrx` traz os binários do PDFium** (alguns MB por ABI). Aceito pelo dono para a revisão no app.
- **Exceção à R19 (aprovada pelo dono em 2026-11-28)** — a fase da negociação muda a entidade `Proposal` junto com o `ProposalDto` que a implementa (o build quebra de outro jeito), e a fase do aceite leva o corpo do consentimento junto com a folha, para nenhuma fase da pilha mandar um consentimento que a pessoa não deu.
- **Consulta automática do contrato (D17)** — até seis `GET` em ~32 s por tela aberta, só em primeiro plano e só com o documento `PENDING`; no caso normal (1 a 2 s) é uma ou duas. Aceito.
- **PDF pronto com a tela fechada** — sem push no caso normal, a família só descobre ao abrir o contrato; o push do back cobre o atraso (> 60 s ou depois de falha), e a navegação por ele é a VAN-100.
- **Mover `DocumentType` para o `core`** mexe em muitos imports do `driver_documents`. Mitigação: fase própria, só de refatoração, sem mudança de comportamento, com os testes do `driver_documents` verdes.

## Open Questions

Nenhuma. (A linha "Contrato" da aba Vans abre o detalhe novo do contrato: decisão do dono em 2026-11-28, D11 e D12.) As pranchetas dos estados do documento (D17) estão no canvas (versão 270), e a extração em texto está no mesmo arquivo de design, seções 5a–5d e 9a–9b.
