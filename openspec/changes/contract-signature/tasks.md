- **Issue no Genwork:** **VAN-32**, a mesma task do back (decisão do dono na VAN-31).
- **Branches empilhadas em fila:**
  - a primeira é a branch da spec, `feat/VAN-32-spec-contract-signature`, criada da `main` e só com esta change do openspec;
  - cada fase `feat/VAN-32-m<n>-<nome>` (R12) nasce da branch anterior, e o PR dela aponta a anterior como base;
  - nada em paralelo, e a pilha inteira entra na `main` de uma vez, junto com a pilha `VAN-32/*` do back.
- **Referência de design:** canvas "Vanep — Telas Mobile", seção "Estudo · Assinatura do contrato (VAN-32)" das páginas Responsável e Motorista (versão `1796426371-77c9`).

```
main ─ spec ─ m1 ─ m2 ─ m3 ─ m4 ─ m5 ─ m6 ─ m7 ─ m8 ─ m9 ─ m10
```

> [!IMPORTANT]
> **Spec numa branch só.** Qualquer mudança de texto da spec que aparecer durante uma fase vai para a branch `feat/VAN-32-spec-contract-signature`, nunca para a branch da fase. Depois, a pilha inteira é rebaseada em cima dela, na ordem.

### Entrega fatiada (R16–R23)

| Fase | Conteúdo | Depende de | Em paralelo com |
|----|----------|------------|---------------|
| Spec | Só esta change do openspec (`feat/VAN-32-spec-contract-signature`) | `main` | — |
| 1 | Domínio da assinatura: entidade, value objects, regras da vez e da recusa (D2), falhas, contrato do repositório e use cases | Branch da spec | — |
| 2 | Dados: DTOs do bloco `signature` e do link, corpo da recusa, datasource, `Environment`, repositório (mapa de `code`), cache do PDF assinado | Fase 1 | — |
| 3 | Fundações no `core`: abridor do navegador do app (e a página legal usando-o), cabeçalho de resultado e linha do tempo extraídos da "Proposta aceita", formatadores de prazo | Fase 2 | — |
| 4 | Estado do detalhe: o mapeador com `ContractSignatureView` (D9) e a consulta automática por motivo no `ContractDetailCubit` (D7), com o preparando, o indisponível e o confirmando | Fase 3 | — |
| 5 | Assinar, lado do responsável: `ContractSigningCubit`, revisão com "Assinar", preparando, indisponível, sem conexão, confirmando e confirmação pendente, card do topo, "Assinaturas", finalizando e assinado com o PDF assinado, "Falar com o motorista", "Faltam {n} h" em "Proposta aceita" | Fase 4 | — |
| 6 | Recusa, nos dois lados: `ContractRefusalCubit`, folha, respostas do back | Fase 5 | — |
| 7 | Lado do motorista: card do topo, "Assinaturas", revisar e assinar, já assinou (409), finalizando, assinado com "Ver alunos da van" | Fase 6 | — |
| 8 | Contrato cancelado, nos dois lados: `ContractCancelledView`, a página e as ações (buscar, novo orçamento, vans, negociações, "Em breve") | Fase 7 | — |
| 9 | Telas exclusivas de falha e bloqueio (`ContractBlockedView`, `ContractBlockedBody`, `ContractBlockedFooter`): `yourEmailInvalid`, `otherPartyPending`, `sendFailedTechnical`, `documentFailed` e `signingUnavailable`, nos dois lados, com "Ver contrato", "Ver dados pessoais" (só em `yourEmailInvalid`), "Suporte Vanep", "Atualizar status" e "Recusar contrato"; e bloqueio de `+` no e-mail no cadastro e na troca de e-mail | Fase 8 | — |
| 10 | Tela própria do contrato assinado (`ContractSignedView`, `ContractSignedBody`, `ContractSignedFooter`, D12c): início do transporte, outra parte, assinaturas, resumo curto com PDF assinado, "Ver contrato completo" e ação principal por papel | Fase 9 | — |

Notas sobre as regras:

- **R20:** o contrato do `ContractRepository` (fase 1) vem antes da implementação (fase 2).
- **R19:** como na VAN-31, as fases 5 a 8 são fatias por tela (cubit, mapeador e página juntos), com os testes primeiro. As fases 1 a 3 são uma camada cada.
- **R23:** as fases 4 e 5 são as que mais podem passar das 600 linhas produtivas e dos 10 arquivos novos. Acima disso, a fase é dividida antes de implementar e ganha uma fase a mais no mesmo lugar da fila.
- **R25/R26:** cada fase leva os próprios testes, escritos antes.
- **R27a:** toda fase termina com `make lint` e `make test` verdes e **para**. O desenvolvedor testa no aparelho ou no emulador contra a pilha local `VAN-32/*` do back, com `VANEP_SIGNATURE_ENABLED=true`, a chave de sandbox da Autentique e, sem túnel para o webhook, `VANEP_SIGNATURE_RECONCILE_AFTER=PT1M`. Só depois da aprovação explícita vem o commit ou o push.
- **R13a:** todo PR leva prints e vídeo na `pr-assets`, em `van-32/`.

## Preparação — branch da spec (`feat/VAN-32-spec-contract-signature`)

- [ ] 0.1 Criar a branch a partir da `main`, só com `openspec/changes/contract-signature/`
- [ ] 0.2 `openspec validate contract-signature --strict`
- [ ] 0.3 Abrir o PR da spec (só depois de aprovação explícita); ele é a base de toda a pilha

## 1. Fase 1 — Domínio da assinatura (`feat/VAN-32-m1-signature-domain`)

- [x] 1.1 Criar a branch a partir da `feat/VAN-32-spec-contract-signature`
- [x] 1.2 Ler a `constitution.md` inteira e o `proposal.md`, o `design.md` e os specs desta change
- [x] 1.3 Testes primeiro para os value objects, depois implementá-los em `contracts/domain/value_objects/`:
  - `SignatureStatus.fromApi` (os 7 status; desconhecido → `null`);
  - `ContractCancelReason.fromApi` (os 5);
  - `ContractRefusalReason` (`fromApi`, `apiName`, `isAllowedFor` com uma linha por motivo e papel, e `reasonsFor` na ordem da folha);
  - `ContractRefusal`: "Outro" sem texto ou com mais de 280 caracteres é recusado; o texto é cortado nas pontas; com outro motivo, o texto não é levado.
- [x] 1.4 Adicionar a entidade abstrata `ContractSignature` e os getters `signature`, `driverToken` e `createdAt` em `Contract`, e o value object `SignatureLink`
- [x] 1.5 Testes primeiro para as regras do D2 (`signatureTurnOf`, `isViewerTurn`, `hasViewerSigned`, `canViewerRefuse`, `missedDeadlineParty`, `wasCancelledAfterSigning`), cobrindo cada status, os dois papéis e o `slotTaken` com as duas assinaturas; depois implementá-las em `contracts/domain/`
- [x] 1.6 Adicionar `SignatureLinkFailure`, `ContractRefusalFailure`, `ContractFailure.signedDocumentNotReady` e os métodos `findSignatureLink`, `refuse` e `downloadSignedDocument` no contrato `ContractRepository`
- [x] 1.7 Testes primeiro para `FindSignatureLink`, `RefuseContract` e `DownloadSignedContractDocument` contra um repositório falso (repassam e devolvem o `Result`); depois implementá-los
- [x] 1.8 Atualizar as fábricas e os fakes de teste que montam `Contract` e o repositório, para a fase passar sozinha
- [x] 1.9 Rodar `make lint` e `make test`; parar para revisão (R27a)
- [ ] 1.10 Abrir o PR (só depois de aprovação explícita)

## 2. Fase 2 — Dados da assinatura (`feat/VAN-32-m2-signature-data`)

- [x] 2.1 Criar a branch a partir da `feat/VAN-32-m1-signature-domain`
- [x] 2.2 Testes primeiro para os DTOs, com JSON copiado do back local (`VAN-32/7`): `signature` em cada status, `null`, enum desconhecido, os horários, `signedPdfSha256`, `cancelReason` e `refusalReason`; `driverToken` e `createdAt` no contrato; o link `{url, deadlineAt}`. Depois criar os DTOs e rodar `make build`
- [x] 2.3 Testes primeiro para o datasource:
  - caminho e método de cada rota nova;
  - o corpo da recusa, com e sem `note`;
  - `?v=` no PDF assinado.

  Depois adicionar `contractSignatureLinkEndpoint`, `contractRefuseEndpoint` e `contractSignedDocumentEndpoint` no `Environment` (R09) e o datasource
- [x] 2.4 Testes primeiro para o repositório: cada linha das tabelas de `code` do spec `contract-signature-data` (link e recusa); o 409 `not_signed` em bytes vira `signedDocumentNotReady` sem gravar no cache; o PDF assinado fica no cache com uma chave própria e é reaproveitado sem requisição; o link nunca é guardado. Depois implementar
- [x] 2.5 Registrar os use cases novos no `contracts_container.dart`; um teste do service locator resolve cada um
- [ ] 2.6 Rodar `make lint` e `make test`; contra o back local, ler o bloco `signature` de um contrato enviado, pedir o link e baixar um PDF assinado com os usuários do seed; parar para revisão (R27a)
- [ ] 2.7 Abrir o PR (só depois de aprovação explícita)

## 3. Fase 3 — Fundações no `core` (`feat/VAN-32-m3-signature-ui-foundations`)

- [x] 3.1 Criar a branch a partir da `feat/VAN-32-m2-signature-data`
- [x] 3.2 Testes primeiro para o `InAppBrowserOpener` (`LaunchMode.inAppBrowserView`, `PlatformException` → `false`); depois implementá-lo em `core/browser/` e fazer o `UrlLauncherLegalPageOpener` delegar para ele. Os testes das páginas legais continuam verdes
- [x] 3.3 Testes primeiro para `formatDayAndTime` e `formatHoursLeft` (D8): fuso do aparelho, arredondamento para baixo, "< 1 h", `null` depois do prazo, `Clock` injetável. Depois implementar em `core/formatters/`, com as chaves pt/en no ARB
- [x] 3.4 Testes de widget primeiro para o `VanepOutcomeHeader` (ícone num círculo com tom, título, subtítulo) e para a `VanepTimeline` (linhas com bolinha concluída, atual, vazia ou com erro, rótulo, linha de apoio, selo opcional e traço entre as bolinhas). Depois extraí-los da `proposal_accepted_page.dart` para o `core/ui`, com os tokens do `VanepPalette` (claro e escuro), e fazer a "Proposta aceita" usá-los sem mudar o que mostra (R06, R10b)
- [ ] 3.5 Rodar `make lint` e `make test`; no aparelho: página legal abrindo como antes e "Proposta aceita" igual; parar para revisão (R27a)
- [ ] 3.6 Abrir o PR (só depois de aprovação explícita)

## 4. Fase 4 — Estado do detalhe (`feat/VAN-32-m4-signature-detail-state`)

- [x] 4.1 Criar a branch a partir da `feat/VAN-32-m3-signature-ui-foundations`
- [x] 4.2 Testes primeiro para o mapeador puro: `ContractSignatureView` para cada linha das tabelas do D9, nos dois lados; `signature: null` igual à VAN-31; documento fora de `ready` igual à VAN-31; o card do topo, a seção "Assinaturas" no lugar de "Partes", o rodapé, as notas, `{alunos}` com plural, o prazo vencido e a linha do PDF (D10). Depois implementar
- [x] 4.3 Testes primeiro (`bloc_test` com `fake_async`) para o `ContractDetailCubit`:
  - com `notSent` e o documento `ready`, pede o link uma vez: `not_sent` vira `preparing`; falha de rede vira `preparing` e a próxima consulta pede o link de novo; `disabled` vira `signingUnavailable`; qualquer outra resposta (200, `not_your_turn`, `not_awaiting`, `already_signed`, 403, 404) é descartada e o contrato é recarregado uma vez, sem abrir nada;
  - `refresh` com 403/404 mostra o mesmo que o `load` mostra para um contrato que não abre;
  - consulta automática por motivo, com prioridade e esperas injetáveis (`ContractPollingSchedules`, D7); troca de motivo recomeça a sequência; `pause`/`resume`, com o confirmando recomeçando do início; `refresh` não reinicia;
  - `startConfirming` sai no primeiro status diferente ou vira `confirmMissing` quando a sequência acaba;
  - `showContract` troca o contrato sem requisição;
  - prazo vencido consulta pela sequência própria (30, 30 e 60 s) e fica em `deadlinePassed` quando ela acaba; o finalizando usa 30, 30, 30 e 60 s.

  Depois implementar
- [x] 4.4 Testes primeiro: os três tipos de push novos não viram alvo em `pushNavigationTargetFrom` (D14)
- [ ] 4.5 Rodar `make lint` e `make test`; parar para revisão (R27a). A tela ainda não muda nesta fase
- [ ] 4.6 Abrir o PR (só depois de aprovação explícita)

## 5. Fase 5 — Assinar, lado do responsável (`feat/VAN-32-m5-client-signing`)

- [x] 5.1 Criar a branch a partir da `feat/VAN-32-m4-signature-detail-state`
- [x] 5.2 Testes primeiro (`bloc_test`) para o `ContractSigningCubit`:
  - `requestSignature`: spinner; 200 abre o `url` e emite "abriu"; abertura `false` vira falha "não abriu";
  - cada linha da tabela do link no D3;
  - nenhum link guardado no estado depois de abrir.

  Depois implementar
- [x] 5.3 Testes primeiro para a volta da revisão (`ContractReviewExit`, D3): navegador aberto fecha com `signingOpened` e o detalhe entra em "Confirmando"; `not_your_turn`, `not_awaiting`, 403 e 404 fecham com `contractChanged` e o detalhe recarrega; `already_signed` fecha com `alreadySigned`, o detalhe recarrega e mostra o aviso; sem conexão, navegador que não abre, erro genérico, preparando e indisponível mantêm a revisão aberta. Depois ligar no `app.dart`, junto do `refreshContractAfter`
- [x] 5.4 Testes de widget primeiro para a revisão:
  - botão "Assinar" e a linha do serviço no card azul;
  - preparando, com o "demorando" e "Atualizar";
  - indisponível;
  - aviso sem conexão com "Tentar" (a caixa continua marcada);
  - "Você já assinou…".

  Depois ligar a revisão ao `ContractSigningCubit` e ao `ContractDetailCubit` do detalhe (`BlocProvider.value`) no `app.dart`, trocando o "Em breve"
- [x] 5.5 Testes de widget primeiro para o detalhe do responsável:
  - "Aguardando sua assinatura" com prazo e chip;
  - "Aguardando o motorista";
  - "Confirmando" com "Abrir a assinatura de novo" e a nota;
  - confirmação pendente com "Abrir a assinatura de novo" e "Atualizar";
  - finalizando, com a nota e a linha do PDF original;
  - assinado, com "Contrato assinado (PDF)";
  - prazo vencido;
  - "Assinaturas" no lugar de "Partes".

  Depois implementar, com todos os textos pt/en do D9 e do D16 no ARB (R10)
- [x] 5.6 Testes primeiro: "Contrato assinado (PDF)" abre o visualizador com a origem `signed` e a versão `signedPdfSha256`; `signedDocumentNotReady` fecha e o detalhe recarrega. Depois dar ao `ContractDocumentCubit` a origem do arquivo (D10)
- [x] 5.7 Testes primeiro: "Falar com o motorista" acha a conversa pelo `driverToken` e a abre, e sem conversa mostra o aviso; "Proposta aceita" mostra "Faltam {n} h" com o `signatureHoursLeft` e só o rótulo sem ele; "Ver contrato" troca a "Proposta aceita" pelo contrato, e voltar leva para a origem. Depois ligar no `app.dart` (D13)
- [ ] 5.8 Rodar `make lint` e `make test`; no aparelho, contra o back local com o sandbox:
  - aceitar uma proposta e ver o preparando virar "Assinar";
  - assinar no navegador do app e voltar ("Confirmando" → "Aguardando o motorista");
  - fechar sem assinar ("Ainda não recebemos sua assinatura") e abrir de novo;
  - modo avião ao tocar em "Assinar";
  - com `VANEP_SIGNATURE_ENABLED=false`, o indisponível;
  - Android e iOS.

  Parar para revisão (R27a)
- [ ] 5.9 Abrir o PR (só depois de aprovação explícita)

## 6. Fase 6 — Recusa, nos dois lados (`feat/VAN-32-m6-contract-refusal`)

- [x] 6.1 Criar a branch a partir da `feat/VAN-32-m5-client-signing`
- [x] 6.2 Testes primeiro (`bloc_test`) para o `ContractRefusalCubit`: escolha do motivo, texto de "Outro", botão habilitado, envio com spinner e cada linha da tabela da recusa no D3 (200 entrega o contrato ao detalhe; 503 e sem resposta mantêm a escolha). Depois implementar
- [x] 6.3 Testes de widget primeiro para a folha: motivos de cada papel na ordem, "Outro" com o campo, contador e limite de 280, subtítulo com o nome da outra parte, erro dentro da folha com "Tentar de novo", nenhuma segunda confirmação, sem arrastar para fechar durante o envio. Depois implementar com `VanepSheet` e os textos no ARB
- [x] 6.4 Testes primeiro: "Recusar contrato" aparece só pelas regras do spec `contract-refusal` (inclusive o motorista antes da vez e nada no indisponível, no confirmando e no prazo vencido). Depois trocar o "Em breve" de "Recusar contrato" no `app.dart`
- [ ] 6.5 Rodar `make lint` e `make test`; no aparelho, contra o back local:
  - o responsável recusa com um motivo e com "Outro";
  - o motorista recusa antes da vez;
  - recusar depois de assinar pelo e-mail (409);
  - com o sandbox fora do ar ou a chave errada (503).

  Parar para revisão (R27a)
- [ ] 6.6 Abrir o PR (só depois de aprovação explícita)

## 7. Fase 7 — Lado do motorista (`feat/VAN-32-m7-driver-signing`)

- [x] 7.1 Criar a branch a partir da `feat/VAN-32-m6-contract-refusal`
- [x] 7.2 Testes de widget primeiro para o detalhe do motorista:
  - "Aguardando {nome}", com e sem prazo, e "Recusar contrato" com a nota;
  - "Sua vez de assinar", com prazo, chip, "Revisar e assinar" e "Recusar contrato";
  - o indisponível no topo;
  - "Confirmando";
  - finalizando, com a nota da rota;
  - assinado, com "Ver alunos da van";
  - "Assinaturas" no lugar de "Partes".

  Depois implementar, com os textos no ARB
- [x] 7.3 Testes primeiro: "Revisar e assinar" do motorista abre a mesma revisão do responsável, com a caixa; o 409 `already_signed` mostra "Você já assinou…" e o detalhe vira finalizando. Depois ligar no `app.dart`
- [x] 7.4 Testes primeiro: "Ver alunos da van" abre os alunos da van do `vehicleToken`, ou as vans do motorista quando a van não está na lista. Depois ligar no `app.dart`
- [ ] 7.5 Rodar `make lint` e `make test`; no aparelho, contra o back local, a pilha inteira:
  - o responsável assina;
  - o motorista recebe o push "Contrato aguardando sua assinatura" e assina;
  - finalizando vira assinado em cerca de 1 min, nos dois aparelhos;
  - "Contrato assinado (PDF)" abre o PDF com as duas assinaturas.

  Parar para revisão (R27a)
- [ ] 7.6 Abrir o PR (só depois de aprovação explícita)

## 8. Fase 8 — Contrato cancelado (`feat/VAN-32-m8-contract-cancelled`)

- [x] 8.1 Criar a branch a partir da `feat/VAN-32-m7-driver-signing`
- [x] 8.2 Testes primeiro para o mapeador `ContractCancelledView`, com cada linha da tabela do D12 nos dois lados:
  - card do motivo (sinal, título, caixinha e linha de validade), linha do tempo, card azul e ações;
  - recusa por "Outro" sem caixinha;
  - quem perdeu o prazo pelo `missedDeadlineParty`;
  - a linha do tempo com os rótulos do D12/D16, sem o motivo ("Você recusou", "João recusou");
  - nomes: primeiro nome nas frases e nome completo no resumo;
  - o caso "cancelado depois de assinado" (`wasCancelledAfterSigning`): card do motivo da equipe Vanep com "não vale mais", as duas assinaturas, a linha final e a linha "Contrato assinado (PDF)"; nenhum outro caso tem a linha do PDF;
  - motivo desconhecido;
  - `CANCELLED` sem `signature` igual à VAN-31;
  - nenhuma data de cancelamento.

  Depois implementar
- [x] 8.3 Testes de widget primeiro para a página de cancelado (cabeçalho com X, cabeçalho de resultado sem subtítulo, card do motivo, "Assinaturas", resumo sem selo, card azul, rodapé), com `VanepOutcomeHeader` e `VanepTimeline`. O `VanepOutcomeHeader` passa a aceitar a falta de subtítulo. Depois implementar, com os textos pt/en no ARB
- [x] 8.4 Testes primeiro para as ações: buscar motoristas, novo orçamento ao `driverToken`, aba Vans, aba Propostas do motorista e "Falar com a equipe Vanep" → "Em breve". Depois ligar no `app.dart`
- [ ] 8.5 Rodar `make lint` e `make test`; no aparelho, contra o back local, cada caso:
  - recusa de cada lado;
  - prazo de cada lado (com `VANEP_SIGNATURE_DEADLINE` curto no back local);
  - vaga preenchida (dois contratos do mesmo aluno);
  - cancelamento pelo admin (painel ou `PATCH`), antes das assinaturas e com o contrato já `SIGNED`.

  Parar para revisão (R27a)
- [ ] 8.6 Abrir o PR (só depois de aprovação explícita)
- [ ] 8.7 Avisar o back: com a pilha do app aprovada no aparelho, marcar o 7.10 (QA no sandbox) e o 7.11 (mobile) da change `contract-signature` do vanep-api-java

## 9. Fase 9 — Telas exclusivas de falha e bloqueio (`feat/VAN-32-m9-contract-blocked-screens`)

- [x] 9.1 Criar a branch a partir da `feat/VAN-32-m8-contract-cancelled`
- [x] 9.2 Testes primeiro para o mapeador `ContractBlockedView` cobrindo os 5 casos (`yourEmailInvalid`, `otherPartyPending`, `sendFailedTechnical`, `documentFailed`, `signingUnavailable`) nos dois papéis, e-mail literal da sessão e fallback sem e-mail. Depois implementar
- [x] 9.3 Testes de widget primeiro para `ContractBlockedBody`, `ContractBlockedFooter`, `ContractDetailPage` (incluindo "Ver contrato" somente leitura, "Ver dados pessoais", "Suporte Vanep", "Atualizar status" e "Recusar contrato"). Depois implementar com `VanepOutcomeHeader(tone: warning)`, `VanepNoticeBanner`, `VanepTimeline`, `VanepMenuCard`, `VanepBottomBar` e textos pt/en no ARB
- [x] 9.4 Testes primeiro no `app.dart` ligando `onOpenPersonalData`, `onTalkToVanep`, `onOpenReadOnlyContract` e `viewerEmail` vindo do `AuthCubit`
- [x] 9.5 Bloquear e-mails com `+` na entrada (cadastro, troca de e-mail em Dados pessoais e cadastro de assistente) e manter copy genérica em `yourEmailInvalid`, com testes unitários e de cubit/widget
- [x] 9.6 Rodar `make lint` e `make test`; testar no aparelho/emulador os 5 estados de bloqueio nos dois perfis; parar para revisão (R27a)
- [ ] 9.7 Abrir o PR (só depois de aprovação explícita)

## 10. Fase 10 — Tela própria do contrato assinado (`feat/VAN-32-m10-contract-signed-screen`)

- [ ] 10.1 Criar a branch a partir da `feat/VAN-32-m9-contract-blocked-screens`
- [ ] 10.2 Testes primeiro para o mapeador `ContractSignedView` (início, outra parte de cada lado, assinaturas em ordem, resumo curto, assinado sem os horários e sem o PDF assinado, `null` fora do `signed`) e para a página (X, "Ver contrato completo", PDF e a ação de cada lado). Depois implementar a tela própria (D12c), tirando do detalhe o card verde, "Ver alunos da van" do rodapé da assinatura e a nota de aditivo no assinado
- [ ] 10.3 Rodar `make lint` e `make test`; testar no aparelho/emulador o contrato assinado nos dois perfis; parar para revisão (R27a)
- [ ] 10.4 Abrir o PR (só depois de aprovação explícita)
