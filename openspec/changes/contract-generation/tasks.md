Issue no Genwork: **VAN-31** (decisão do dono: o trabalho do mobile vai na mesma task do back). Branches empilhadas em fila (decisão do dono): a primeira é a branch da spec, `feat/VAN-31-spec-contract-generation`, criada da `main` e só com esta change do openspec; cada fase `feat/VAN-31-m<n>-<nome>` (R12) nasce da branch anterior e o PR dela aponta a anterior como base. Nada em paralelo. A pilha inteira entra na `main` de uma vez. Referência de design: canvas "Vanep — Telas Mobile", seção "Estudo · Contrato gerado no aceite (VAN-31)", extraída em `/Users/joaojales/OpenBot/Shared/vanep/design/van-31-contrato-gerado-no-aceite.md`.

```
main ─ spec ─ m1 ─ m2 ─ m3 ─ m4 ─ m5 ─ m6 ─ m7 ─ m8 ─ m9 ─ m10 ─ m11
```

> [!IMPORTANT]
> **Spec numa branch só.** Qualquer mudança de texto da spec que aparecer durante a implementação de uma fase vai para a branch `feat/VAN-31-spec-contract-generation`, nunca para a branch da fase; depois, a pilha inteira é rebaseada em cima dela, na ordem.

> [!NOTE]
> **Ponto de partida.** Por decisão do dono, a pilha parte da `main` atual, sem as PRs abertas #207/#208 (VAN-89) e #210 (VAN-116). As fases 1, 2 e 3 mexem em arquivos que essas PRs também mexem; quem entrar depois faz o rebase (design, Riscos).

### Entrega fatiada (R16–R23)

| Fase | Conteúdo | Depende de | Em paralelo com |
|----|----------|------------|---------------|
| Spec | Só esta change do openspec (`feat/VAN-31-spec-contract-generation`) | `main` | — |
| 1 | `DocumentType` e `documentTypeLabel` no `core`; dados da negociação para a VAN-31 (campos novos da proposta e do resumo, `code` das falhas, `AcceptRejection`, `SendRejection`) | Branch da spec | — |
| 2 | Aceite do responsável: as duas entradas, checagem de endereço, folha e corpo do consentimento, aguardando liberação, folhas de recusa | Fase 1 | — |
| 3 | Montar proposta do motorista: textos de situação com gênero, elegibilidade da van, aviso de análise, folha de bloqueio, endereço, texto da taxa | Fase 2 | — |
| 4 | Domínio do `contracts`: entidades, value objects (com o estado do documento), falha, contrato do repositório e use cases | Fase 3 | — |
| 5 | Dados do `contracts` (DTOs com o estado do documento, datasource com o PDF no cache, repositório, `Environment`, container) e o `client_vans` lendo os contratos por ele (R06a) | Fase 4 | — |
| 6 | `pdfrx`, `VanepPdfView` / `VanepPdfViewerPage`, e os documentos do motorista abrindo o PDF no app (saem `FileOpener` e `open_filex`) | Fase 5 | — |
| 7 | Detalhe do contrato do responsável, cláusulas em destaque, documento em preparação e consulta automática, ações "Em breve", entradas (inclusive a linha "Contrato" da aba Vans e o "Ver contrato" de "Proposta aceita") | Fase 6 | — |
| 8 | Revisão do contrato (3b/3c), estados do PDF (4a–4c) e o 409 do documento não pronto | Fase 7 | — |
| 9 | Detalhe do contrato do motorista (com o documento em preparação) e "Ver contrato" | Fase 8 | — |
| 10 | Selos de credencial na lista de propostas do motorista e card de cadastro da Início em 4 etapas | Fase 9 | — |
| 11 | Cadastro do motorista ligado ao back (`GET /me/onboarding`, `POST /me/submit-onboarding`): conclusão por etapa, envio para análise, linha do tempo do card e a M0 · Documentos (D16) | Fase 10 | — |

> [!IMPORTANT]
> **PDF gerado depois do aceite (D17, decisão do dono em 2026-11-29).** O back passou a gerar o PDF do contrato por job, e o documento ganhou um estado. As fases 4, 5, 7, 8 e 9 já estavam prontas e ganham as tarefas com sufixo de letra (4.4a, 4.5a, 5.2a, 5.3a, 7.2a–7.5d, 8.2a, 9.2a), feitas na branch de cada fase, com a pilha rebaseada depois; cada uma dessas fases volta a parar para revisão no aparelho (R27a) antes do push.

Notas sobre as regras:

- **Pilha em fila e fases juntadas** (decisões do dono): nada em paralelo; nenhuma fase pequena demais. A mudança do `DocumentType` para o `core` entra na fase 1, a primeira que precisa dele; o domínio do contrato fica numa fase só (4); os DTOs, o datasource, o repositório e a consolidação do `client_vans` ficam na fase 5; o visualizador e o uso dele nos documentos do motorista ficam na fase 6; os selos e o card de cadastro, os dois ajustes pequenos do motorista, ficam na fase 10.
- **R23** — o dono aceita passar um pouco das 600 linhas produtivas e dos 10 arquivos novos por PR. As fases 4, 5, 7 e 8 são as que mais podem passar; acima disso, a fase é dividida antes de implementar, ganhando uma fase a mais no mesmo lugar da fila.
- **R20** — contratos antes: a fase 4 entrega o contrato `ContractRepository` e a fase 5 a implementação dele.
- **R19** — exceção aprovada pelo dono em 2026-11-28: a fase 1 muda a entidade `Proposal` junto com o `ProposalDto` que a implementa (o build quebra de outro jeito), e a fase 2 leva o corpo do consentimento (datasource) junto com a folha (apresentação), para nenhuma versão do app mandar um consentimento que a pessoa não deu. A fase 1 também leva o `DocumentType` para o `core`, e a fase 5 a consolidação do `client_vans`, ambas refatorações sem mudança de comportamento.
- **R25/R26** — cada fase leva os próprios testes, escritos antes.
- **R27a** — toda fase termina com `make lint` e `make test` verdes e **para** para o desenvolvedor testar no aparelho ou emulador contra a pilha local do back `VAN-31/*`, esperando aprovação explícita antes de qualquer commit ou push. Todo PR leva prints e vídeo (R13a) na `pr-assets`, em `van-31/`.

## Preparação — branch da spec (`feat/VAN-31-spec-contract-generation`)

- [x] 0.1 Criar a branch a partir da `main`, só com `openspec/changes/contract-generation/`
- [x] 0.2 Abrir o PR da spec (só depois de aprovação explícita); ele é a base de toda a pilha

## 1. Fase 1 — `DocumentType` no core e dados da negociação (`feat/VAN-31-m1-negotiation-data`)

- [x] 1.1 Criar a branch a partir da `feat/VAN-31-spec-contract-generation`
- [x] 1.2 Ler a `constitution.md` inteira e o `proposal.md`, o `design.md` e os specs desta change
- [x] 1.3 Mover `driver_documents/domain/value_objects/document_type.dart` (`DocumentType` e `DocumentKind`) para `lib/core/domain/document_type.dart` e o `documentTypeLabel` para `lib/core/formatters/`, trocando os imports, sem cópia; `grep -rn "enum DocumentType" lib` encontra uma definição; os testes do `driver_documents` continuam verdes
- [x] 1.4 Testes primeiro para o `ProposalDto` e o `ProposalSummaryDto` com JSON do back local (`VAN-31/6-document-http`): `contractToken` (nulo e preenchido), `awaitingCredentials`, `pendingCredentials` (nulo para o responsável; duas entradas com `inReview` para o motorista, lidas como `DocumentType`). Depois adicionar os getters em `Proposal`, `ProposalSummary` e `PendingCredential` (D5), atualizar os DTOs e rodar `make build`
- [x] 1.5 Testes primeiro para o `negotiationFailureFrom`: 409 e 422 guardam `detail` e `code`; 400 guarda `code` (`proposal.accept.consent_required`); `failedCredentials` vira uma lista. Depois adicionar o `code` nas três falhas
- [x] 1.6 Testes primeiro para `AcceptRejection.fromCode` e `SendRejection.fromFailure` (cada linha das tabelas do D3; desconhecido → `null`; `SendCredentialsInvalid` com os `DocumentType`); depois implementá-los em `negotiations/domain/value_objects/`
- [x] 1.7 Atualizar os testes existentes que montam `Proposal`, `ProposalSummary` ou as falhas, para cada teste passar nesta branch sozinha
- [x] 1.8 Rodar `make lint` e `make test`; parar para revisão (R27a) — *revisão única no fim da pilha, por decisão do dono*
- [x] 1.9 Abrir o PR (só depois de aprovação explícita)

## 2. Fase 2 — Aceite do responsável (`feat/VAN-31-m2-client-accept`)

- [x] 2.1 Criar a branch a partir da `feat/VAN-31-m1-negotiation-data`
- [x] 2.2 Testes primeiro para `ChildDataConsent` (só concedido) e `AcceptProposal(token, consent:)`; o datasource faz `POST` de `{"childDataConsent": true}`. Depois implementar
- [x] 2.3 Testes primeiro (`bloc_test`) para o `AcceptConsentCubit` (desmarcada → não confirma; marcada → confirma) e para o `ProposalDetailCubit`: "Aceitar" consulta a prontidão (gap `ADDRESS` → folha de endereço; falha → segue); `accept(consent)` com sucesso abre "Proposta aceita"; cada `AcceptRejection` fica exposta para a folha dela (`consentRequired` reabre a folha de consentimento); código desconhecido mantém o tratamento do `detail` de hoje; `awaitingCredentials` desabilita o aceite. Depois implementar
- [x] 2.4 Testes primeiro para a entrada do chat: `openProposalAcceptance` abre o detalhe com o fluxo de aceite por cima, sem aceitar sozinho. Depois trocar a entrada e remover `confirmProposalAcceptance`, `acceptsOnOpen`, `loadAndAccept` e as chaves de ARB da confirmação antiga (R43)
- [x] 2.5 Testes de widget primeiro para a folha de consentimento, o aviso "Aguardando liberação" e as cinco folhas de recusa com textos (`<dd/mm>` = `validUntil`) e ações ("Pedir ajuste", "Abrir conversa", "Cadastrar" → callback `openPersonalAddress`). Depois implementar, com todos os textos no ARB (R10), e passar o callback no `app.dart`
- [x] 2.6 Rodar `make lint` e `make test`; no aparelho contra o back local: aceitar pelo rodapé e pelo chat; aceitar sem endereço; cada recusa (horário tomado, desatualizada, vencida, sem endereço, motorista regularizando); proposta segurada; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [x] 2.7 Abrir o PR (só depois de aprovação explícita)

## 3. Fase 3 — Montar proposta do motorista (`feat/VAN-31-m3-driver-composer`)

- [x] 3.1 Criar a branch a partir da `feat/VAN-31-m2-client-accept`
- [x] 3.2 Testes primeiro para os textos de situação com gênero (vencido/a, recusado/a, pendente, em análise) para os 7 tipos; depois adicionar as mensagens `select` no `app_pt.arb` e no `app_en.arb` e a função em `core/formatters/`; rodar `make translate`
- [x] 3.3 Testes primeiro para `offerEligibilityOf` (D6): cada `ComplianceState` com e sem envio pendente, para requisitos do motorista e da van, requisitos opcionais ignorados; primeiro motivo; depois implementar
- [x] 3.4 Testes primeiro (`bloc_test`) para o montar proposta: carrega o compliance com as vans (falha → todas selecionáveis); van bloqueada não é selecionável; aviso de análise; `FindMyPersonalAddress` sem endereço → aviso e envio desabilitado, que somem depois de salvar o endereço (falha na consulta → envio habilitado); `SendCredentialsInvalid` → dados da folha com nomes, placa e situações, rascunho mantido; `SendDriverAddressRequired` → aviso. Depois implementar
- [x] 3.5 Testes de widget primeiro para o seletor de van (7a), o aviso de análise (7c), a folha de bloqueio (7b), o aviso de endereço (8d) e a linha de apoio "Garante a vaga." no campo da taxa (chave própria, rótulo compartilhado intacto). Depois implementar e passar o callback `openPersonalAddress` no `app.dart`
- [x] 3.6 Rodar `make lint` e `make test`; no aparelho contra o back local: enviar com van vencida, com documento em análise, com certidão recusada, sem endereço; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [x] 3.7 Abrir o PR (só depois de aprovação explícita)

## 4. Fase 4 — Domínio do contrato (`feat/VAN-31-m4-contract-domain`)

- [x] 4.1 Criar a branch a partir da `feat/VAN-31-m3-driver-composer`
- [x] 4.2 Testes primeiro para `ContractStatus.fromApi` (os 8 status; desconhecido → `null`) e `ContractClauseKey.fromApi` (as 6 chaves; desconhecida → `null`); depois implementá-los em `contracts/domain/value_objects/`
- [x] 4.3 Adicionar as entidades abstratas `Contract`, `ContractItem`, `ContractDocumentInfo`, `ContractSummary`, `ContractClause` e o value object `ContractPdf`, reaproveitando `ScheduleSlot`, `RouteLeg`, `OperationShift` e `ClockTime` (`core/domain/schedule/`) e `Weekday`; dinheiro em centavos (D2)
- [x] 4.4 Adicionar `ContractFailure` (`network`, `notFound`, `forbidden`, `unexpected`) e o contrato `ContractRepository` (D1)
- [x] 4.4a Testes primeiro para `ContractDocumentAvailability.fromApi` (`PENDING`, `READY`, `FAILED`; desconhecido → `unknown`) e para `ContractDocumentInfo.readyVersion` (só `ready` devolve o `pdfSha256`). Depois adicionar o enum em `contracts/domain/value_objects/`, o `availability` e o `pdfSha256` anulável no `ContractDocumentInfo`, e `documentNotReady` no `ContractFailure` (D17; o nome não colide com o `ContractDocumentStatus` do cubit)
- [x] 4.5 Testes primeiro para os use cases `FindContract`, `FindContractSummary`, `DownloadContractDocument` e `FindContractsOfLink` contra um repositório falso (repassam e devolvem o `Result`); depois implementá-los
- [x] 4.5a Atualizar os testes e as fábricas de teste que montam `ContractDocumentInfo` (o `availability` e o `pdfSha256` anulável), para a fase passar sozinha
- [x] 4.6 Rodar `make lint` e `make test`; parar para revisão (R27a) — *revisão única no fim da pilha, por decisão do dono*
- [x] 4.7 Abrir o PR (só depois de aprovação explícita)

## 5. Fase 5 — Dados do contrato e `client_vans` no `contracts` (`feat/VAN-31-m5-contract-data`)

- [x] 5.1 Criar a branch a partir da `feat/VAN-31-m4-contract-domain`
- [x] 5.2 Testes primeiro para os DTOs com JSON copiado do back local: contrato (com e sem `document`, `vehicleToken` `null`, dois itens, slots com `MONDAY`…), resumo (seis cláusulas, sem `enrollmentFee`, `weekdays`), lista de um vínculo; `BigDecimal` → centavos. Depois criar os DTOs e rodar `make build`
- [x] 5.2a Testes primeiro para o documento do `ContractDto` com JSON do back novo: `PENDING` com `pdfSha256: null`, `READY` com hash, `FAILED`, status desconhecido → `unknown`, `READY` sem hash → `unknown`. Depois ler o `status` e deixar o `pdfSha256` anulável no DTO; `make build`
- [x] 5.3 Testes primeiro para o datasource: caminho e método de cada operação; `?v=` no documento; 404/403/sem resposta → as falhas; o PDF salvo pelo token e pelo `pdfSha256`, e reaproveitado sem requisição. Depois adicionar `contractEndpoint`, `contractSummaryEndpoint` e `contractDocumentEndpoint` no `Environment` (R09), o datasource e o repositório
- [x] 5.3a Testes primeiro para o repositório: 409 `contract.document.not_ready` do `/document` → `documentNotReady`; outro 409 → `unexpected`; nada é salvo no cache nesse caso. Depois implementar o mapeamento (D17)
- [x] 5.3b Testes primeiro: o 409 do `/document` chega com o corpo em bytes (`ResponseType.bytes`) e ainda vira `documentNotReady`; `readProblemCode` lê o `code` de um `Map` ou de bytes JSON e devolve `''` para bytes que não são JSON. Depois decodificar o corpo em `problem_detail.dart` (D17)
- [x] 5.4 Adicionar `contracts_container.dart` e registrá-lo no `main.dart`; um teste do service locator resolve cada use case
- [x] 5.5 Testes primeiro: a regra de escolha do contrato da van sobre `Contract` (mesma prioridade de hoje); as telas de Vans mostram os mesmos dados de antes. Depois fazer o `client_vans` usar o `FindContractsOfLink` e apagar o `ClientVanContract` e a leitura de JSON de contrato do `ClientVansRemoteDataSource` (R06a)
- [x] 5.6 `grep -rn "ClientVanContract\|clientDriverContractsEndpoint" lib` só encontra o datasource do `contracts`
- [x] 5.7 Rodar `make lint` e `make test`; ler um contrato gerado, o resumo e o PDF contra o back local com os usuários do seed; no aparelho, a aba Vans com e sem contrato; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [x] 5.8 Abrir o PR (só depois de aprovação explícita)

## 6. Fase 6 — Visualizador de PDF no app (`feat/VAN-31-m6-pdf-viewer`)

- [x] 6.1 Criar a branch a partir da `feat/VAN-31-m5-contract-data`
- [x] 6.2 Pedir ao dono para confirmar a versão do `pdfrx` (a estável mais recente publicada há pelo menos duas semanas); adicioná-la; confirmar que o `flutter build ios --no-codesign` não recria um Podfile (SPM) e que o build Android passa; registrar no PR a diferença de tamanho do APK/AAB — *pdfrx 2.12.1; builds, lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [x] 6.3 Testes de widget primeiro para a `VanepPdfView` (indicador "Página n de N", callback de página, arquivo inválido → "Não deu para abrir o arquivo.") e para a `VanepPdfViewerPage` (título, legenda, ações); depois implementá-las em `lib/core/ui/`, os únicos arquivos que importam o `pdfrx`, com os textos no ARB
- [x] 6.4 Testes primeiro: "Abrir PDF" na conferência do envio (M5) e "Ver arquivo" de um PDF no detalhe do documento abrem a `VanepPdfViewerPage`; imagens continuam abrindo na tela de imagem; falha no download avisa sem sair. Depois trocar os dois pontos de uso (`onOpenPdf` no `app.dart` e `DocumentFileCubit`)
- [x] 6.5 Remover `FileOpener`, `SystemFileOpener`, o registro e os testes deles, e o `open_filex` do `pubspec.yaml`, quando `grep -rn "FileOpener\|open_filex" lib test` não encontrar mais nada (R43)
- [x] 6.6 Rodar `make lint` e `make test`; no Android e no iOS, abrir um PDF escaneado, um PDF escolhido e uma CNH enviada em PDF; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [x] 6.7 Abrir o PR (só depois de aprovação explícita)

## 7. Fase 7 — Detalhe do contrato do responsável (`feat/VAN-31-m7-client-contract`)

- [x] 7.1 Criar a branch a partir da `feat/VAN-31-m6-pdf-viewer`
- [x] 7.2 Testes primeiro para o mapeador puro `buildContractDetailView(contract, summary, viewer)`: total e linha de parcelas, van, um card por aluno com o embarque e a tabela de dias e horários (uma linha por dia, uma coluna por trecho, "—" no trecho que o dia não tem), partes, linha de situação por lado, ações por lado e por status. Depois implementar
- [ ] 7.2a Testes primeiro para o mapeador com o estado do documento: `ContractDocumentView` (`none`, `ready`, `generating`, `slow`, `unavailable`) por `availability` e pela sequência esgotada; `unknown` → `unavailable`; linha de situação (`statusLine`, `statusHint` e ícones) só com `ready` ou sem documento, nos dois lados; rodapé de assinatura e "Recusar contrato" só com `ready`; linha do PDF desabilitada com "Gerando…"/"Indisponível no momento" nos dois lados; avisos por lado. Depois trocar `showsSignActions`/`hasDocument` por ele (D17)
- [x] 7.3 Testes primeiro (`bloc_test`) para o `ContractDetailCubit`: carrega o contrato e, só com `document`, o resumo; qualquer falha → erro com tentar de novo; 403/404 → sai. Depois implementar
- [ ] 7.3a Testes primeiro (`bloc_test` com `fake_async`) para a consulta automática: com `pending`, recarrega só o contrato em 1, 2, 3, 5, 8 e 13 s, sem pedir o resumo de novo e sem voltar a "carregando"; para com `ready`, `failed`, `unknown` e no `close`; esgotada → "demorando"; falha de rede no meio conta como tentativa; `pause` cancela a espera, `resume` recarrega uma vez e continua a sequência; `refresh` recarrega sem reiniciar; `failed` não consulta. Depois implementar, com as esperas injetáveis (D17)
- [x] 7.4 Testes de widget primeiro para a página de detalhe (lado do responsável), a página de cláusulas em destaque e "Recusar contrato" → "Em breve". Depois implementar, reaproveitando seções e linhas do `core/ui` (R10a/R10b)
- [x] 7.5 Testes primeiro para as entradas: "Proposta aceita" → detalhe do contrato; proposta `ACCEPTED` com `contractToken` → "Ver contrato"; linha "Contrato" do detalhe da van (aba Vans) → detalhe do contrato da van, e van sem contrato continua como hoje. Depois implementar e remover a folha resumida de contrato do `client_vans` (`_showContractSheet`) com as chaves de ARB que só ela usa (R43)
- [ ] 7.5a Testes de widget primeiro para o `VanepNoticeBanner` com `tone` (`attention` padrão, `info`), `leading` (spinner) e a ação visível (`actionLabel`/`onAction`, botão de contorno com ícone dentro do aviso), e para o `VanepPrimaryButton` com `leading` e o desabilitado neutro (cinza), sem mudar os usos de hoje. Depois implementar no `core/ui`, com os tokens do tom de informação e do desabilitado neutro no `VanepPalette`, claro e escuro (D17)
- [ ] 7.5b Testes de widget primeiro para o detalhe do responsável em `pending`, "demorando" e `failed` (5a–5c: aviso azul em `pending` e "demorando", âmbar em `failed`; sem o card "Aguardando sua assinatura", que aparece quando fica `ready`; rodapé cinza desabilitado com e sem spinner; linha do PDF; cláusulas liberadas; "Atualizar"; puxar para atualizar) e para a página observando o ciclo de vida do app (`pause`/`resume` no cubit). Depois implementar, com os textos pt/en do D17 no ARB (R10)
- [ ] 7.5c Testes primeiro: "Proposta aceita" (5d) com o subtítulo "Estamos preparando o seu contrato.", a etapa atual "Documento do contrato" com spinner e "Gerando" entre o aceite e "Sua assinatura", e o botão "Ver contrato" (só com `contractToken`); `pushNavigationTargetFrom` com o tipo `CONTRACT_DOCUMENT_READY` → `null`. Depois trocar os textos de "Proposta aceita" e apagar a chave `proposalAcceptedReviewAndSign` se ninguém mais usar (R43)
- [ ] 7.5d Teste primeiro: em "Proposta aceita", a etapa "Sua assinatura" aparece só com o rótulo, sem prazo nem "Faltam …" (o prazo conta do documento `READY` e é da VAN-32)
- [ ] 7.5e Testes primeiro: "Proposta aceita" segue o documento do contrato (`AcceptedDocumentStep`): `READY` → "Pronto", "Sua assinatura" atual e o subtítulo de pronto; demorando e `FAILED` sem spinner; o `app.dart` liga a página ao `ContractDetailCubit` do `contractToken`, pausa ao abrir o detalhe e retoma ao voltar. Depois implementar (D17)
- [ ] 7.6 Rodar `make lint` e `make test`; no aparelho: aceitar uma proposta e cair no contrato dela; reabrir por "Encerradas"; abrir pela aba Vans; contra o back local, o aviso "Gerando…" virando o contrato pronto sozinho, o "demorando" (job do PDF parado) e o `FAILED`; app em segundo plano e de volta; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29; de novo com o D17 em 2026-11-30*
- [ ] 7.7 Abrir o PR (só depois de aprovação explícita)

## 8. Fase 8 — Revisão do contrato e PDF (`feat/VAN-31-m8-contract-document`)

- [ ] 8.1 Criar a branch a partir da `feat/VAN-31-m7-client-contract`
- [ ] 8.2 Testes primeiro (`bloc_test`) para o `ContractDocumentCubit`: carregando → pronto; falha → tentar de novo; mesmo `pdfSha256` reaproveita o arquivo. Depois implementar
- [ ] 8.2a Testes primeiro (`bloc_test`): `documentNotReady` → `notReady` (não `failed`); a revisão e o visualizador fecham com esse resultado e o detalhe recarrega o contrato; as duas páginas só abrem com `readyVersion` (o `app.dart` deixa de ler `document.pdfSha256` direto). Depois implementar (D17)
- [ ] 8.3 Testes primeiro para a regra da revisão: caixa desabilitada até a última página ter aparecido uma vez; continua habilitada depois de voltar; "Assinar contrato" só habilita marcada e abre "Em breve"; o link "cláusulas em destaque" abre as cláusulas. Depois implementar a página de revisão
- [ ] 8.4 Testes de widget primeiro para a página do visualizador: carregando ("Abrindo o contrato…"), falha ("Não foi possível abrir o contrato" + "Tentar de novo"), pronto com "Compartilhar" e "Baixar". Depois implementar, reaproveitando o `share_plus` e o jeito de baixar que já existe
- [ ] 8.5 Rodar `make lint` e `make test`; no aparelho: ler até o fim, compartilhar, salvar, falha em modo avião e tentar de novo; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29; de novo com o D17 em 2026-11-30*
- [ ] 8.6 Abrir o PR (só depois de aprovação explícita)

## 9. Fase 9 — Contrato do motorista (`feat/VAN-31-m9-driver-contract`)

- [ ] 9.1 Criar a branch a partir da `feat/VAN-31-m8-contract-document`
- [ ] 9.2 Testes primeiro: o mapeador e a página no lado do motorista ("Aguardando Paula assinar", "Alunos" com a tabela de dias e horários de cada aluno, nota do endereço completo, "Motorista · você", sem as ações do responsável, PDF sem a caixa); "Ver contrato" numa proposta `ACCEPTED` do motorista. Depois implementar
- [ ] 9.2a Testes de widget primeiro para o detalhe do motorista em `pending`, "demorando" e `failed` (9a/9b: aviso do motorista azul ou âmbar, sem a linha "Aguardando <nome> assinar" e com ela de volta quando fica `ready`, "Contrato completo em PDF" desabilitada com "Gerando…"/"Indisponível no momento", cláusulas liberadas, "Atualizar"). Depois implementar, com os textos pt/en do D17 no ARB
- [ ] 9.3 Rodar `make lint` e `make test`; no aparelho: a família aceita, o motorista abre o contrato ainda `PENDING`, vê ficar pronto e abre o PDF; o `FAILED`; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29; de novo com o D17 em 2026-11-30*
- [ ] 9.4 Abrir o PR (só depois de aprovação explícita)

## 10. Fase 10 — Selos na lista e card de cadastro do motorista (`feat/VAN-31-m10-driver-badges-registration`)

- [ ] 10.1 Criar a branch a partir da `feat/VAN-31-m9-driver-contract`
- [ ] 10.2 Testes primeiro para o agrupamento da lista (credencial pendente com `inReview: false` → "Pendentes"; todas `inReview: true` → "Aguardando resposta") e o texto do selo ("<documento> · reenvie", "<documento> em análise", "+n"); depois implementar sobre os campos que a fase 1 trouxe para o `ProposalSummary`
- [ ] 10.3 Teste de widget primeiro para o card de cadastro: quatro etapas numeradas em ordem, "Continuar", nenhum dos seis rótulos antigos. Depois mudar o `DriverIncompleteCard`, apagar as chaves de ARB antigas e atualizar o `TODO(VAN-66)` (D13)
- [ ] 10.4 Rodar `make lint` e `make test`; no aparelho contra o back local: lista com proposta travada pelo motorista e pela Vanep; Início de um motorista com cadastro incompleto; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [ ] 10.5 Abrir o PR (só depois de aprovação explícita)

## 11. Fase 11 — Cadastro do motorista ligado ao back e M0 · Documentos (`feat/VAN-31-m11-driver-onboarding-flow`)

- [ ] 11.1 Criar a branch a partir da `feat/VAN-31-m10-driver-badges-registration`
- [ ] 11.2 Testes primeiro para a leitura do `GET /me/onboarding` (o que falta em cada etapa, CNH reprovada, pendentes da van mais perto de completa, `submittedAt`), das áreas (falha deixa a etapa pendente) e do `POST /me/submit-onboarding` (recusa 422 com `detail`, 500 não é recusa). Depois implementar o `RegistrationProgress`, o DTO, o datasource e o repositório (D16)
- [ ] 11.3 Testes primeiro para o `submitRegistration` do cubit: envia com as quatro etapas e recarrega; não envia sem áreas; mostra o `detail` da recusa; falha inesperada; o comando seguinte limpa o motivo. Depois implementar
- [ ] 11.4 Testes de widget primeiro para o card: etapas em ordem sem o rodapé, checks e a etapa atual, linha de apoio de cada caso da CNH, "Enviar para análise" só com as quatro etapas, "Enviado em dd/mm" no card em análise, "Corrigir e reenviar" abre a etapa e "Reenviar para análise" envia. Depois implementar e apagar o `driverHomeIncompleteFooter`
- [ ] 11.5 Testes primeiro para a M0 (pendências com o aviso de Dados profissionais, sem "Em dia", nada enquanto carrega, a escolha fecha a folha) e para o shell (atalho Documentos abre a M0 e recarrega a Início; "Continuar" e a linha abrem a etapa). Depois implementar a folha, a `LinkedDriverHomeNavigation` e a ligação no `app.dart`
- [ ] 11.6 Remover o `ServiceAreasOnboardingBanner`, a lógica dele no `DriverShell`, as chaves `serviceAreasOnboarding*` e os testes dele (R43)
- [ ] 11.6a Visual (pedido do dono): traço ligando as etapas, halo na etapa atual no lugar de "Agora", o `.navy` do canvas numa só `vanepBrandSurfaceDecoration` para todos os perfis; tela Cadastrar Van no padrão dos formulários (`VanepAppBar`, `VanepPageHeader`, campos obrigatórios com exemplo, botão no `VanepBottomBar`, "Concluir" do teclado envia), sem a frase "Cadastre sua van para os clientes…", e "Cadastrar Van" com V maiúsculo
- [ ] 11.6b Tela "Onde você atende" no padrão do app (pedido do dono): `VanepAppBar` e `VanepPageHeader` sem a frase "Quanto mais específico…", lista "Suas regiões · N de 10" num `VanepMenuCard` com "Cidade inteira" no aviso âmbar, erro do back num `VanepNoticeBanner`, "Salvar regiões" no `VanepBottomBar` só com mudança, "Regiões salvas." e volta ao salvar; falha ao carregar vira erro com "Tentar novamente" e trava a edição (salvar substitui todas as áreas)
- [ ] 11.6c Card "Em análise" (pedido do dono): linha do tempo com as bolinhas ligadas por um traço (verde até a etapa atual), etapa atual com halo no lugar de "Agora" (vale também para o card de reprovado), sem o link "Ver o que foi enviado"; saem as chaves `driverHomeSeeSentDocuments` e `driverHomeIncompleteStepNow`
- [ ] 11.6d Revisão da fase: sem o `canSubmit` não lido, o `DriverHomeTokens.brandSheen` órfão, o `homeNavigation` do `DriverShell` que ninguém passa e a releitura do perfil depois das áreas (só servia ao banner; a Central da van já recarrega); cores do card pelos tokens que já existiam; leitor de tela sem repetir o título da etapa atual
- [ ] 11.6e Primeiros passos do responsável no padrão do card do motorista (pedido do dono): `VanepStepsCard` no `core/ui` usado pelos dois perfis; "Continuar" abre a etapa atual, as linhas pendentes abrem o seu destino, sem "Agora" e sem a frase de introdução; saem as chaves que só o card antigo usava
- [ ] 11.7 Rodar `make lint` e `make test`; no aparelho contra o back local: motorista novo passa pelas quatro etapas, envia e cai em "Em análise"; M0 pelo atalho; reprovado reenviando; parar para revisão (R27a) — *lint, testes e aparelho confirmados pelo dono em 2026-11-29*
- [ ] 11.8 Abrir o PR (só depois de aprovação explícita)
