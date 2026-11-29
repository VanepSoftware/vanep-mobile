Issue no Genwork: **VAN-31** (decisão do dono: o trabalho do mobile vai na mesma task do back). Branches empilhadas em fila (decisão do dono): a primeira é a branch da spec, `feat/VAN-31-spec-contract-generation`, criada da `main` e só com esta change do openspec; cada fase `feat/VAN-31-m<n>-<nome>` (R12) nasce da branch anterior e o PR dela aponta a anterior como base. Nada em paralelo. A pilha inteira entra na `main` de uma vez. Referência de design: canvas "Vanep — Telas Mobile", seção "Estudo · Contrato gerado no aceite (VAN-31)", extraída em `/Users/joaojales/OpenBot/Shared/vanep/design/van-31-contrato-gerado-no-aceite.md`.

```
main ─ spec ─ m1 ─ m2 ─ m3 ─ m4 ─ m5 ─ m6 ─ m7 ─ m8 ─ m9 ─ m10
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
| 4 | Domínio do `contracts`: entidades, value objects, falha, contrato do repositório e use cases | Fase 3 | — |
| 5 | Dados do `contracts` (DTOs, datasource com o PDF no cache, repositório, `Environment`, container) e o `client_vans` lendo os contratos por ele (R06a) | Fase 4 | — |
| 6 | `pdfrx`, `VanepPdfView` / `VanepPdfViewerPage`, e os documentos do motorista abrindo o PDF no app (saem `FileOpener` e `open_filex`) | Fase 5 | — |
| 7 | Detalhe do contrato do responsável, cláusulas em destaque, ações "Em breve", entradas (inclusive a linha "Contrato" da aba Vans) | Fase 6 | — |
| 8 | Revisão do contrato (3b/3c) e estados do PDF (4a–4c) | Fase 7 | — |
| 9 | Detalhe do contrato do motorista e "Ver contrato" | Fase 8 | — |
| 10 | Selos de credencial na lista de propostas do motorista e card de cadastro da Início em 4 etapas | Fase 9 | — |

Notas sobre as regras:

- **Pilha em fila e fases juntadas** (decisões do dono): nada em paralelo; nenhuma fase pequena demais. A mudança do `DocumentType` para o `core` entra na fase 1, a primeira que precisa dele; o domínio do contrato fica numa fase só (4); os DTOs, o datasource, o repositório e a consolidação do `client_vans` ficam na fase 5; o visualizador e o uso dele nos documentos do motorista ficam na fase 6; os selos e o card de cadastro, os dois ajustes pequenos do motorista, ficam na fase 10.
- **R23** — o dono aceita passar um pouco das 600 linhas produtivas e dos 10 arquivos novos por PR. As fases 4, 5, 7 e 8 são as que mais podem passar; acima disso, a fase é dividida antes de implementar, ganhando uma fase a mais no mesmo lugar da fila.
- **R20** — contratos antes: a fase 4 entrega o contrato `ContractRepository` e a fase 5 a implementação dele.
- **R19** — exceção aprovada pelo dono em 2026-11-28: a fase 1 muda a entidade `Proposal` junto com o `ProposalDto` que a implementa (o build quebra de outro jeito), e a fase 2 leva o corpo do consentimento (datasource) junto com a folha (apresentação), para nenhuma versão do app mandar um consentimento que a pessoa não deu. A fase 1 também leva o `DocumentType` para o `core`, e a fase 5 a consolidação do `client_vans`, ambas refatorações sem mudança de comportamento.
- **R25/R26** — cada fase leva os próprios testes, escritos antes.
- **R27a** — toda fase termina com `make lint` e `make test` verdes e **para** para o desenvolvedor testar no aparelho ou emulador contra a pilha local do back `VAN-31/*`, esperando aprovação explícita antes de qualquer commit ou push. Todo PR leva prints e vídeo (R13a) na `pr-assets`, em `van-31/`.

## Preparação — branch da spec (`feat/VAN-31-spec-contract-generation`)

- [x] 0.1 Criar a branch a partir da `main`, só com `openspec/changes/contract-generation/`
- [ ] 0.2 Abrir o PR da spec (só depois de aprovação explícita); ele é a base de toda a pilha — *pendente: a pilha fica só local até o dono liberar o PR*

## 1. Fase 1 — `DocumentType` no core e dados da negociação (`feat/VAN-31-m1-negotiation-data`)

- [ ] 1.1 Criar a branch a partir da `feat/VAN-31-spec-contract-generation`
- [ ] 1.2 Ler a `constitution.md` inteira e o `proposal.md`, o `design.md` e os specs desta change
- [ ] 1.3 Mover `driver_documents/domain/value_objects/document_type.dart` (`DocumentType` e `DocumentKind`) para `lib/core/domain/document_type.dart` e o `documentTypeLabel` para `lib/core/formatters/`, trocando os imports, sem cópia; `grep -rn "enum DocumentType" lib` encontra uma definição; os testes do `driver_documents` continuam verdes
- [ ] 1.4 Testes primeiro para o `ProposalDto` e o `ProposalSummaryDto` com JSON do back local (`VAN-31/6-document-http`): `contractToken` (nulo e preenchido), `awaitingCredentials`, `pendingCredentials` (nulo para o responsável; duas entradas com `inReview` para o motorista, lidas como `DocumentType`). Depois adicionar os getters em `Proposal`, `ProposalSummary` e `PendingCredential` (D5), atualizar os DTOs e rodar `make build`
- [ ] 1.5 Testes primeiro para o `negotiationFailureFrom`: 409 e 422 guardam `detail` e `code`; 400 guarda `code` (`proposal.accept.consent_required`); `failedCredentials` vira uma lista. Depois adicionar o `code` nas três falhas
- [ ] 1.6 Testes primeiro para `AcceptRejection.fromCode` e `SendRejection.fromFailure` (cada linha das tabelas do D3; desconhecido → `null`; `SendCredentialsInvalid` com os `DocumentType`); depois implementá-los em `negotiations/domain/value_objects/`
- [ ] 1.7 Atualizar os testes existentes que montam `Proposal`, `ProposalSummary` ou as falhas, para cada teste passar nesta branch sozinha
- [ ] 1.8 Rodar `make lint` e `make test`; parar para revisão (R27a)
- [ ] 1.9 Abrir o PR (só depois de aprovação explícita)

## 2. Fase 2 — Aceite do responsável (`feat/VAN-31-m2-client-accept`)

- [ ] 2.1 Criar a branch a partir da `feat/VAN-31-m1-negotiation-data`
- [ ] 2.2 Testes primeiro para `ChildDataConsent` (só concedido) e `AcceptProposal(token, consent:)`; o datasource faz `POST` de `{"childDataConsent": true}`. Depois implementar
- [ ] 2.3 Testes primeiro (`bloc_test`) para o `AcceptConsentCubit` (desmarcada → não confirma; marcada → confirma) e para o `ProposalDetailCubit`: "Aceitar" consulta a prontidão (gap `ADDRESS` → folha de endereço; falha → segue); `accept(consent)` com sucesso abre "Proposta aceita"; cada `AcceptRejection` fica exposta para a folha dela (`consentRequired` reabre a folha de consentimento); código desconhecido mantém o tratamento do `detail` de hoje; `awaitingCredentials` desabilita o aceite. Depois implementar
- [ ] 2.4 Testes primeiro para a entrada do chat: `openProposalAcceptance` abre o detalhe com o fluxo de aceite por cima, sem aceitar sozinho. Depois trocar a entrada e remover `confirmProposalAcceptance`, `acceptsOnOpen`, `loadAndAccept` e as chaves de ARB da confirmação antiga (R43)
- [ ] 2.5 Testes de widget primeiro para a folha de consentimento (um e dois filhos), o aviso "Aguardando liberação" e as cinco folhas de recusa com textos (`<dd/mm>` = `validUntil`) e ações ("Pedir ajuste", "Abrir conversa", "Cadastrar" → callback `openPersonalAddress`). Depois implementar, com todos os textos no ARB (R10), e passar o callback no `app.dart`
- [ ] 2.6 Rodar `make lint` e `make test`; no aparelho contra o back local: aceitar pelo rodapé e pelo chat; aceitar sem endereço; cada recusa (horário tomado, desatualizada, vencida, sem endereço, motorista regularizando); proposta segurada; parar para revisão (R27a)
- [ ] 2.7 Abrir o PR (só depois de aprovação explícita)

## 3. Fase 3 — Montar proposta do motorista (`feat/VAN-31-m3-driver-composer`)

- [ ] 3.1 Criar a branch a partir da `feat/VAN-31-m2-client-accept`
- [ ] 3.2 Testes primeiro para os textos de situação com gênero (vencido/a, recusado/a, pendente, em análise) para os 7 tipos; depois adicionar as mensagens `select` no `app_pt.arb` e no `app_en.arb` e a função em `core/formatters/`; rodar `make translate`
- [ ] 3.3 Testes primeiro para `offerEligibilityOf` (D6): cada `ComplianceState` com e sem envio pendente, para requisitos do motorista e da van, requisitos opcionais ignorados; primeiro motivo; depois implementar
- [ ] 3.4 Testes primeiro (`bloc_test`) para o montar proposta: carrega o compliance com as vans (falha → todas selecionáveis); van bloqueada não é selecionável; aviso de análise; `FindMyPersonalAddress` sem endereço → aviso e envio desabilitado, que somem depois de salvar o endereço (falha na consulta → envio habilitado); `SendCredentialsInvalid` → dados da folha com nomes, placa e situações, rascunho mantido; `SendDriverAddressRequired` → aviso. Depois implementar
- [ ] 3.5 Testes de widget primeiro para o seletor de van (7a), o aviso de análise (7c), a folha de bloqueio (7b), o aviso de endereço (8d) e a linha de apoio "Garante a vaga." no campo da taxa (chave própria, rótulo compartilhado intacto). Depois implementar e passar o callback `openPersonalAddress` no `app.dart`
- [ ] 3.6 Rodar `make lint` e `make test`; no aparelho contra o back local: enviar com van vencida, com documento em análise, com certidão recusada, sem endereço; parar para revisão (R27a)
- [ ] 3.7 Abrir o PR (só depois de aprovação explícita)

## 4. Fase 4 — Domínio do contrato (`feat/VAN-31-m4-contract-domain`)

- [ ] 4.1 Criar a branch a partir da `feat/VAN-31-m3-driver-composer`
- [ ] 4.2 Testes primeiro para `ContractStatus.fromApi` (os 8 status; desconhecido → `null`) e `ContractClauseKey.fromApi` (as 6 chaves; desconhecida → `null`); depois implementá-los em `contracts/domain/value_objects/`
- [ ] 4.3 Adicionar as entidades abstratas `Contract`, `ContractItem`, `ContractDocumentInfo`, `ContractSummary`, `ContractClause` e o value object `ContractPdf`, reaproveitando `ScheduleSlot`, `RouteLeg`, `OperationShift` e `ClockTime` (`core/domain/schedule/`) e `Weekday`; dinheiro em centavos (D2)
- [ ] 4.4 Adicionar `ContractFailure` (`network`, `notFound`, `forbidden`, `unexpected`) e o contrato `ContractRepository` (D1)
- [ ] 4.5 Testes primeiro para os use cases `FindContract`, `FindContractSummary`, `DownloadContractDocument` e `FindContractsOfLink` contra um repositório falso (repassam e devolvem o `Result`); depois implementá-los
- [ ] 4.6 Rodar `make lint` e `make test`; parar para revisão (R27a)
- [ ] 4.7 Abrir o PR (só depois de aprovação explícita)

## 5. Fase 5 — Dados do contrato e `client_vans` no `contracts` (`feat/VAN-31-m5-contract-data`)

- [ ] 5.1 Criar a branch a partir da `feat/VAN-31-m4-contract-domain`
- [ ] 5.2 Testes primeiro para os DTOs com JSON copiado do back local: contrato (com e sem `document`, `vehicleToken` `null`, dois itens, slots com `MONDAY`…), resumo (seis cláusulas, sem `enrollmentFee`, `weekdays`), lista de um vínculo; `BigDecimal` → centavos. Depois criar os DTOs e rodar `make build`
- [ ] 5.3 Testes primeiro para o datasource: caminho e método de cada operação; `?v=` no documento; 404/403/sem resposta → as falhas; o PDF salvo pelo token e pelo `pdfSha256`, e reaproveitado sem requisição. Depois adicionar `contractEndpoint`, `contractSummaryEndpoint` e `contractDocumentEndpoint` no `Environment` (R09), o datasource e o repositório
- [ ] 5.4 Adicionar `contracts_container.dart` e registrá-lo no `main.dart`; um teste do service locator resolve cada use case
- [ ] 5.5 Testes primeiro: a regra de escolha do contrato da van sobre `Contract` (mesma prioridade de hoje); as telas de Vans mostram os mesmos dados de antes. Depois fazer o `client_vans` usar o `FindContractsOfLink` e apagar o `ClientVanContract` e a leitura de JSON de contrato do `ClientVansRemoteDataSource` (R06a)
- [ ] 5.6 `grep -rn "ClientVanContract\|clientDriverContractsEndpoint" lib` só encontra o datasource do `contracts`
- [ ] 5.7 Rodar `make lint` e `make test`; ler um contrato gerado, o resumo e o PDF contra o back local com os usuários do seed; no aparelho, a aba Vans com e sem contrato; parar para revisão (R27a)
- [ ] 5.8 Abrir o PR (só depois de aprovação explícita)

## 6. Fase 6 — Visualizador de PDF no app (`feat/VAN-31-m6-pdf-viewer`)

- [ ] 6.1 Criar a branch a partir da `feat/VAN-31-m5-contract-data`
- [ ] 6.2 Pedir ao dono para confirmar a versão do `pdfrx` (a estável mais recente publicada há pelo menos duas semanas); adicioná-la; confirmar que o `flutter build ios --no-codesign` não recria um Podfile (SPM) e que o build Android passa; registrar no PR a diferença de tamanho do APK/AAB
- [ ] 6.3 Testes de widget primeiro para a `VanepPdfView` (indicador "Página n de N", callback de página, arquivo inválido → "Não deu para abrir o arquivo.") e para a `VanepPdfViewerPage` (título, legenda, ações); depois implementá-las em `lib/core/ui/`, os únicos arquivos que importam o `pdfrx`, com os textos no ARB
- [ ] 6.4 Testes primeiro: "Abrir PDF" na conferência do envio (M5) e "Ver arquivo" de um PDF no detalhe do documento abrem a `VanepPdfViewerPage`; imagens continuam abrindo na tela de imagem; falha no download avisa sem sair. Depois trocar os dois pontos de uso (`onOpenPdf` no `app.dart` e `DocumentFileCubit`)
- [ ] 6.5 Remover `FileOpener`, `SystemFileOpener`, o registro e os testes deles, e o `open_filex` do `pubspec.yaml`, quando `grep -rn "FileOpener\|open_filex" lib test` não encontrar mais nada (R43)
- [ ] 6.6 Rodar `make lint` e `make test`; no Android e no iOS, abrir um PDF escaneado, um PDF escolhido e uma CNH enviada em PDF; parar para revisão (R27a)
- [ ] 6.7 Abrir o PR (só depois de aprovação explícita)

## 7. Fase 7 — Detalhe do contrato do responsável (`feat/VAN-31-m7-client-contract`)

- [ ] 7.1 Criar a branch a partir da `feat/VAN-31-m6-pdf-viewer`
- [ ] 7.2 Testes primeiro para o mapeador puro `buildContractDetailView(contract, summary, viewer)`: total e linha de parcelas, van, um card por aluno com o embarque e a tabela de dias e horários (uma linha por dia, uma coluna por trecho, "—" no trecho que o dia não tem), partes, linha de situação por lado, ações por lado e por status. Depois implementar
- [ ] 7.3 Testes primeiro (`bloc_test`) para o `ContractDetailCubit`: carrega o contrato e, só com `document`, o resumo; qualquer falha → erro com tentar de novo; 403/404 → sai. Depois implementar
- [ ] 7.4 Testes de widget primeiro para a página de detalhe (lado do responsável), a página de cláusulas em destaque e "Recusar contrato" → "Em breve". Depois implementar, reaproveitando seções e linhas do `core/ui` (R10a/R10b)
- [ ] 7.5 Testes primeiro para as entradas: "Proposta aceita" → detalhe do contrato; proposta `ACCEPTED` com `contractToken` → "Ver contrato"; linha "Contrato" do detalhe da van (aba Vans) → detalhe do contrato da van, e van sem contrato continua como hoje. Depois implementar e remover a folha resumida de contrato do `client_vans` (`_showContractSheet`) com as chaves de ARB que só ela usa (R43)
- [ ] 7.6 Rodar `make lint` e `make test`; no aparelho: aceitar uma proposta e cair no contrato dela; reabrir por "Encerradas"; abrir pela aba Vans; parar para revisão (R27a)
- [ ] 7.7 Abrir o PR (só depois de aprovação explícita)

## 8. Fase 8 — Revisão do contrato e PDF (`feat/VAN-31-m8-contract-document`)

- [ ] 8.1 Criar a branch a partir da `feat/VAN-31-m7-client-contract`
- [ ] 8.2 Testes primeiro (`bloc_test`) para o `ContractDocumentCubit`: carregando → pronto; falha → tentar de novo; mesmo `pdfSha256` reaproveita o arquivo. Depois implementar
- [ ] 8.3 Testes primeiro para a regra da revisão: caixa desabilitada até a última página ter aparecido uma vez; continua habilitada depois de voltar; "Assinar contrato" só habilita marcada e abre "Em breve"; o link "cláusulas em destaque" abre as cláusulas. Depois implementar a página de revisão
- [ ] 8.4 Testes de widget primeiro para a página do visualizador: carregando ("Abrindo o contrato…"), falha ("Não foi possível abrir o contrato" + "Tentar de novo"), pronto com "Compartilhar" e "Baixar". Depois implementar, reaproveitando o `share_plus` e o jeito de baixar que já existe
- [ ] 8.5 Rodar `make lint` e `make test`; no aparelho: ler até o fim, compartilhar, salvar, falha em modo avião e tentar de novo; parar para revisão (R27a)
- [ ] 8.6 Abrir o PR (só depois de aprovação explícita)

## 9. Fase 9 — Contrato do motorista (`feat/VAN-31-m9-driver-contract`)

- [ ] 9.1 Criar a branch a partir da `feat/VAN-31-m8-contract-document`
- [ ] 9.2 Testes primeiro: o mapeador e a página no lado do motorista ("Aguardando Paula assinar", "Alunos" com a tabela de dias e horários de cada aluno, nota do endereço completo, "Motorista · você", sem as ações do responsável, PDF sem a caixa); "Ver contrato" numa proposta `ACCEPTED` do motorista. Depois implementar
- [ ] 9.3 Rodar `make lint` e `make test`; no aparelho: a família aceita, o motorista abre o contrato e o PDF; parar para revisão (R27a)
- [ ] 9.4 Abrir o PR (só depois de aprovação explícita)

## 10. Fase 10 — Selos na lista e card de cadastro do motorista (`feat/VAN-31-m10-driver-badges-registration`)

- [ ] 10.1 Criar a branch a partir da `feat/VAN-31-m9-driver-contract`
- [ ] 10.2 Testes primeiro para o agrupamento da lista (credencial pendente com `inReview: false` → "Pendentes"; todas `inReview: true` → "Aguardando resposta") e o texto do selo ("<documento> · reenvie", "<documento> em análise", "+n"); depois implementar sobre os campos que a fase 1 trouxe para o `ProposalSummary`
- [ ] 10.3 Teste de widget primeiro para o card de cadastro: quatro etapas numeradas em ordem, "Continuar", nenhum dos seis rótulos antigos. Depois mudar o `DriverIncompleteCard`, apagar as chaves de ARB antigas e atualizar o `TODO(VAN-66)` (D13)
- [ ] 10.4 Rodar `make lint` e `make test`; no aparelho contra o back local: lista com proposta travada pelo motorista e pela Vanep; Início de um motorista com cadastro incompleto; parar para revisão (R27a)
- [ ] 10.5 Abrir o PR (só depois de aprovação explícita)
