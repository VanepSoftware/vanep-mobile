- **Issue no Genwork:** **VAN-63**, a mesma das listas do back (o back cita VAN-62/VAN-63 na stack `VAN-125/*`).
- **Branches empilhadas em fila:**
  - a primeira é a branch da spec, `feat/VAN-63-spec-contract-listings`, criada da `main` e só com esta change do openspec;
  - cada fase `feat/VAN-63-m<n>-<nome>` (R12) nasce da branch anterior, e o PR dela aponta a anterior como base;
  - nada em paralelo. A pilha entra na `main` depois da stack `VAN-125/*` do back estar no ar.
- **Referência de design:** artefato "Vanep — Telas Mobile", versão `1797107068-fb17`: `moto-contratos-1-lista`, `-1b-muitos`, `-1c-todos-ativos`, `resp-contratos-1-lista` e `-1b-encerrados`. Valem as decisões do `proposal.md` onde o canvas difere, principalmente no título das linhas do motorista.

```
main ─ spec ─ m1 ─ m2 ─ m3 ─ m4 ─ m5
```

> [!IMPORTANT]
> **Spec numa branch só.** Qualquer mudança de texto da spec que aparecer durante uma fase vai para `feat/VAN-63-spec-contract-listings`, nunca para a branch da fase. Depois, a pilha inteira é rebaseada em cima dela, na ordem.

### Entrega fatiada (R16–R23)

| Fase | Conteúdo | Depende de | Em paralelo com |
|----|----------|------------|---------------|
| Spec | Só esta change do openspec | `main` | — |
| 1 | Domínio: `ContractListGroup`, `ContractListItem`, `ContractListCounts`, `ContractListPage`, `signatureTurnOfStatus` (D2), métodos novos no contrato `ContractRepository`, `ListMyContracts` e `CountMyContracts` | Branch da spec | — |
| 2 | Dados: endpoints no `Environment`, `ContractListItemDto`, leitura da página e dos contadores no datasource, `ContractRepositoryImpl` e registro no container | Fase 1 | — |
| 3 | Linha e tela de grupo: `contractListRowViewOf` e `ContractListRowView` (D5), widget `ContractListRow`, `ContractGroupCubit` (paginação, busca com debounce, refresh) e `ContractGroupPage` com a rota `openContractGroup` | Fase 2 | — |
| 4 | Motorista: `DriverContractsOverviewCubit` e o segmento "Contratos" do `DriverProposalsTab` (seções, "Ver todos", card "Encerrados", vazio, erro e recarga ao voltar) | Fase 3 | — |
| 5 | Responsável: `DriverContractsOverviewCubit` e seus widgets viram `ContractsOverview*`, com o papel como parâmetro; `ClientContractsPage` ("Pendentes", "Ativos" e card "Encerrados") e o atalho `HomeShortcut.contracts` ligado a ela | Fase 4 | — |

Notas sobre as regras:

- **R20:** o contrato do `ContractRepository` (fase 1) vem antes da implementação (fase 2).
- **R19:** as fases 1 e 2 são uma camada cada. As fases 3 a 5 são fatias por tela (cubit, mapeador e página juntos), com os testes primeiro, como na VAN-31 e na VAN-32.
- **R23:** uma fase que passe de 600 linhas ou de 10 arquivos novos continua sendo uma fase só, com um PR só; o PR avisa o tamanho.
- **R25/R26:** cada fase leva os próprios testes, escritos antes.
- **R27a:** toda fase termina com `make lint` e `make test` verdes e **para**. O desenvolvedor testa no aparelho ou no emulador contra a stack local `VAN-125/*` do back, com contratos nos três grupos para o responsável e para o motorista. Só depois da aprovação explícita vem o commit ou o push.
- **R13a:** todo PR leva prints e vídeo na `pr-assets`, em `van-63/`.

## Preparação — branch da spec (`feat/VAN-63-spec-contract-listings`)

- [x] 0.1 Criar a branch a partir da `main`, só com `openspec/changes/contract-listings/`
- [x] 0.2 `openspec validate contract-listings --strict` passa
- [x] 0.3 Abrir o PR da spec (só depois de aprovação explícita); ele é a base de toda a pilha

## 1. Fase 1 — Domínio das listas (`feat/VAN-63-m1-contract-list-domain`)

- [x] 1.1 Criar a branch a partir da `feat/VAN-63-spec-contract-listings`
- [x] 1.2 Ler a `constitution.md` inteira e o `proposal.md`, o `design.md` e os specs desta change
- [x] 1.3 Testes primeiro para `ContractListGroup` (`apiName` dos três grupos e o grupo de cada `ContractStatus`, com `superseded` → `null`) e para `ContractListCounts` (`inProgress`, `isEmpty`); depois implementá-los em `contracts/domain/value_objects/`. Verificar com `fvm flutter test test/modules/contracts/domain`
- [x] 1.4 Adicionar a entidade abstrata `ContractListItem` e o value object `ContractListPage` (D1)
- [x] 1.5 Testes primeiro para `signatureTurnOfStatus`, com os 7 status, e para `signatureTurnOf`, que continua igual delegando a ela (D2); depois implementar em `signature_rules.dart`. Os testes atuais de `signature_rules` seguem verdes
- [x] 1.6 Adicionar `findMyContracts` e `countMyContracts` no contrato `ContractRepository` (D3) e atualizar os fakes de teste do repositório
- [x] 1.7 Testes primeiro para `ListMyContracts` e `CountMyContracts` contra um repositório falso (repassam grupo, página e busca e devolvem o `Result`); depois implementá-los
- [x] 1.8 Rodar `make lint` e `make test`; parar para revisão (R27a)

## 2. Fase 2 — Dados das listas (`feat/VAN-63-m2-contract-list-data`)

- [x] 2.1 Criar a branch a partir da `feat/VAN-63-m1-contract-list-domain`
- [x] 2.2 Testes primeiro para o `Environment`: `myContractsEndpoint` termina em `/api/contracts/me`, e `myContractCountsEndpoint` em `/api/contracts/me/counts`; depois implementar
- [x] 2.3 Testes primeiro para `ContractListItemDto.fromJson`, com fixtures de JSON do back:
  - item com `signature` e sem `signature`;
  - `dependentNames` vazio;
  - `closedAt` em `CLOSED`;
  - `signature.status` desconhecido → `null`;
  - `cancelReason` lido.

  Depois implementar o DTO (R04) e rodar `dart run build_runner build --delete-conflicting-outputs` (R15)
- [x] 2.4 Testes primeiro para o datasource com `Dio` falso:
  - a query leva `group`, `page`, `size=20` e `q` só quando não está vazio;
  - lê `content`, `last` e `totalElements`;
  - descarta o item com status de contrato desconhecido;
  - lê `{pending, active, closed}`.

  Depois implementar `findMyContracts` e `countMyContracts` no `ContractRemoteDataSource`
- [x] 2.5 Testes primeiro para o `ContractRepositoryImpl`: sucesso, sem conexão → `network`, 403 → `forbidden` e resto → `unexpected`; depois implementar e registrar os use cases novos no `contracts_container.dart`
- [x] 2.6 Rodar `make lint` e `make test`; parar para revisão (R27a), conferindo com o back local que as duas rotas respondem como os fixtures

## 3. Fase 3 — Linha de contrato e tela de grupo (`feat/VAN-63-m3-contract-group-page`)

- [x] 3.1 Criar a branch a partir da `feat/VAN-63-m2-contract-list-data`
- [x] 3.2 Testes primeiro para `contractListRowViewOf` (D5), cobrindo cada cenário do spec `contract-list-row`:
  - título e subtítulo por papel, com nomes juntados e sem alunos;
  - "Assinar" na vez de quem vê, sem prazo;
  - "Aguardando" para `NOT_SENT`, `SEND_FAILED`, `FINISHING`, vez da outra parte e `signature` nulo;
  - "Ativo" só no responsável e "Suspenso" nos dois;
  - encerrado neutro e sem rótulo.

  Depois implementá-lo em `contracts/presentation/formatters/`
- [x] 3.3 Adicionar os textos em `app_pt.arb` e `app_en.arb`:
  - rótulos "Assinar", "Aguardando", "Ativo" e "Suspenso";
  - títulos dos grupos;
  - "{n} contratos ativos" no plural;
  - "Buscar responsável";
  - vazios por grupo e busca sem resultado.

  Rodar `fvm flutter gen-l10n`
- [x] 3.4 Widget `ContractListRow`, com avatar com inicial, título, subtítulo, rótulo e chevron, só com tokens do design system (R10a/R10b). Teste de widget que confere os textos de uma linha "Assinar" e de uma encerrada
- [x] 3.5 Testes primeiro (`bloc_test`) para o `ContractGroupCubit` (D6):
  - primeira carga, vazio e erro;
  - `loadMore` com `last`, sem pedido duplo e falha que mantém os itens;
  - `refresh` mantendo a busca;
  - busca com debounce de 300 ms;
  - resposta atrasada de uma busca antiga descartada;
  - busca limpa volta à lista sem `q`.

  Depois implementar
- [x] 3.6 `ContractGroupPage`:
  - cabeçalho do grupo;
  - total "{n} contratos ativos" em "Ativos";
  - campo de busca só em "Ativos" do motorista;
  - esqueleto, erro com "Tentar de novo", vazio e busca sem resultado;
  - rolagem infinita e puxar para atualizar;
  - toque que abre `openContract` com o papel e recarrega ao voltar (D7).

  Adicionar a rota `openContractGroup` em `app.dart` e o `registerFactoryParam` do cubit. Testes de widget cobrem a busca visível só em "Ativos" do motorista e o vazio
- [x] 3.7 Rodar `make lint` e `make test`; parar para revisão (R27a). Nesta fase a tela de grupo só é testada no aparelho pela fase 4

## 4. Fase 4 — Segmento "Contratos" do motorista (`feat/VAN-63-m4-driver-contracts-segment`)

- [x] 4.1 Criar a branch a partir da `feat/VAN-63-m3-contract-group-page`
- [x] 4.2 Testes primeiro (`bloc_test`) para o `DriverContractsOverviewCubit` (D6):
  - pede `counts` e as primeiras páginas de `PENDING` e `ACTIVE`;
  - pula o grupo com total zero;
  - os três zerados → vazio;
  - falha → erro;
  - `refresh`.

  Depois implementar
- [x] 4.3 Trocar o `VanepComingSoon` do segmento "Contratos" no `DriverProposalsTab`:
  - seções "Pendentes" e "Ativos" com total e até 5 linhas, escondidas com zero;
  - "Ver todos os {n} pendentes/ativos" com mais de 5;
  - card "Encerrados" só com `closed > 0`;
  - estado vazio;
  - carga só na primeira vez que o segmento é escolhido;
  - puxar para atualizar no segmento;
  - recarga ao voltar de um contrato ou de uma tela de grupo.

  Negociações não perde o estado ao trocar de segmento
- [x] 4.4 Testes de widget do segmento, com os cenários de `driver-contracts-segment`: 2 pendentes, 3 ativos e encerrados; 19 ativos com "Ver todos"; sem pendentes; tudo zerado
- [x] 4.5 Rodar `make lint` e `make test`; parar para o teste no aparelho (R27a): segmento, "Ver todos os ativos" com busca por responsável, "Encerrados", assinar a partir da lista e voltar com a lista atualizada

## 5. Fase 5 — Tela "Contratos" do responsável (`feat/VAN-63-m5-client-contracts-screen`)

- [ ] 5.1 Criar a branch a partir da `feat/VAN-63-m4-driver-contracts-segment`
- [ ] 5.2 Renomear o `DriverContractsOverviewCubit`, seu estado e os widgets do segmento para `ContractsOverview*` e passar o `ContractViewer` para a prévia (D6). O segmento do motorista passa `driver`. Os testes da fase 4 seguem valendo com os nomes novos
- [ ] 5.3 `ClientContractsPage`:
  - cabeçalho "Contratos";
  - `ContractsOverviewSection` com `viewer: client`: "Pendentes", "Ativos", "Ver todos" e card "Encerrados", que abrem `openContractGroup(group, client)`;
  - vazio, erro e puxar para atualizar;
  - recarga ao voltar.

  Rota `openClientContracts` em `app.dart`
- [ ] 5.4 Ligar `HomeShortcut.contracts` no `client_home_tab.dart` a um callback `onContractsTapped`, que abre a tela, como o de propostas (D8). A regra de atalho aceso (`ResolveEnabledShortcuts`) não muda. Teste de widget: o toque em "Contratos" chama o callback e não abre mais "Em breve"
- [ ] 5.5 Testes de widget da tela, com os cenários de `client-contracts-screen`: um pendente e um ativo; muitos ativos; só encerrados; recusou e voltou
- [ ] 5.6 Rodar `make lint` e `make test`; parar para o teste no aparelho (R27a): atalho da Início, "Pendentes", "Ativos", "Ver todos", "Encerrados" e recusar a partir da lista com a lista atualizada
