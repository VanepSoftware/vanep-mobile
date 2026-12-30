## Context

O motivo e o contrato do back estão no `proposal.md`, e o comportamento está nos specs. Aqui fica o que pesa no "como":

- O módulo `contracts` já tem o detalhe por token (`openContract` / `contractDetailRoute` em `app.dart`, com `ContractViewer`), `ContractStatus`, `SignatureStatus` e `ContractCancelReason` com `fromApi`. Também tem a regra da vez em `signature_rules.dart` (`signatureTurnOf(ContractSignature)`), o `ContractFailure` (`network`, `notFound`, `forbidden`, `unexpected`…) e o `ContractRepository`.
- A rolagem infinita da aba Propostas (`DriverNegotiationsCubit.loadMore`) já mostra o padrão de página do Spring (`content`, `last`, `totalElements`), lido em `negotiation_payloads.dart`. O value object de página (`NegotiationPage<T>`) mora no módulo `negotiations`.
- O segmento "Contratos" é um valor de `DriverProposalsSegment`, guardado no `DriverNegotiationsState`. Hoje mostra `VanepComingSoon`.
- O atalho `HomeShortcut.contracts` cai em `openUnavailableFeature` no `client_home_tab.dart`.
- A busca já tem `VanepSearchField`, e o avatar com inicial é o `VanepInitialAvatar` / `VanepPersonAvatar`.

## Goals / Non-Goals

**Goals:**

- Uma regra só (R06a) para a linha de contrato, usada pelas quatro listas: a prévia do motorista, a do responsável, a tela de grupo e os encerrados.
- Ordem, grupos, busca e exclusão de `SUPERSEDED` ficam no back. O app não reordena nem filtra.
- O detalhe, a assinatura e a recusa continuam como estão. A lista só leva até eles.

**Non-Goals:**

- Cache local da lista ou atualização em tempo real por push. A lista recarrega ao aparecer e ao voltar.
- Mexer na ordem ou no conteúdo do canvas da Início do responsável (VAN-41).

## Decisions

### D1 — Tipos do domínio no módulo `contracts`

- `ContractListGroup` (enum `pending`, `active`, `closed`, com `apiName`).
- `ContractListItem` (entidade abstrata): `token`, `status`, `clientName`, `driverName`, `dependentNames`, `startsOn`, `endsOn`, `signatureStatus?`, `signatureDeadlineAt?`, `cancelReason?`, `closedAt?`. O bloco `signature` do back vira campos soltos do item. Ele não é um `ContractSignature`: aquele tipo exige horários e códigos que a lista não traz.
- `ContractListCounts` (value object `pending`, `active`, `closed`, com `inProgress` = `pending + active` e `isEmpty`).
- `ContractListPage` (value object `items`, `isLast`, `totalElements`).

**Alternativa rejeitada:** levar `NegotiationPage<T>` para o `core` e reusar. Seria mais limpo, mas mexe no módulo `negotiations` e nos testes dele fora do escopo desta change. Fica anotado como dívida (R44) no PR da fase 1.

### D2 — A vez de quem vê sai do status

`signature_rules.dart` ganha `signatureTurnOfStatus(SignatureStatus)`, e `signatureTurnOf(ContractSignature)` passa a delegar para ela. A linha usa `signatureTurnOfStatus(item.signatureStatus) == viewer`. Assim a regra de quem está na vez continua com um dono só (R06a).

### D3 — Repositório e use cases

`ContractRepository` ganha:

- `findMyContracts({required ContractListGroup group, required int page, String? query})` → `Result<ContractFailure, ContractListPage>`;
- `countMyContracts()` → `Result<ContractFailure, ContractListCounts>`.

Os use cases são `ListMyContracts` e `CountMyContracts`. O tamanho da página (20) é constante do datasource, e a prévia de 5 linhas do motorista corta a primeira página na apresentação, sem pedir `size=5`. Assim a prévia e a tela "Ver todos" compartilham a mesma primeira página do back, sem uma segunda forma de chamar.

O 403 `contract.me.not_party_role` cai em `ContractFailure.forbidden`. Não há tela própria, porque assistente e admin não chegam a essas telas.

### D4 — Dados

- **`Environment`:** `myContractsEndpoint` (`$contractsEndpoint/me`) e `myContractCountsEndpoint` (`$contractsEndpoint/me/counts`).
- **`ContractListItemDto`:** `freezed` e `json_serializable` (R04), com `status`, `signature.status` e `signature.cancelReason` lidos por `fromApi`. Um status de contrato desconhecido descarta o item, como o resto do módulo faz com valores fora do enum. Um status de assinatura desconhecido vira `null` e a linha cai em "Aguardando".
- **Página:** lida com os mesmos campos do Spring do módulo de negociações (`content`, `last`, `totalElements`).
- **Query:** `group`, `page`, `size` e `q` só quando não vazio.

### D5 — Linha de contrato: `ContractListRowView`

Uma função pura, `contractListRowViewOf(ContractListItem item, ContractViewer viewer)`, devolve `ContractListRowView`: `title`, `subtitle`, `avatarName`, `isMuted`, `badge` (`sign`, `waiting`, `active`, `suspended` ou nenhum). A linha não mostra o prazo da assinatura, que fica no detalhe do contrato. O widget `ContractListRow` só desenha esse view, e as cores e textos do selo saem de uma extensão de apresentação. O grupo é derivado do `status` do item (`AWAITING_SIGNATURES` → pendente, e assim por diante), sem depender de qual lista pediu.

Juntar nomes ("Ana e Pedro", "Júlia, Enzo e Lívia") reusa o `joinFirstNames` de `core/formatters/names_formatter.dart` (R06). Os `dependentNames` do snapshot podem vir com nome completo, e a linha mostra só o primeiro nome, como o canvas.

### D6 — Estado das telas

- **`ContractGroupCubit`** (tela de grupo): `group`, `viewer`, `query`, itens, `isLast`, `totalElements`, `status` (`loading`, `ready`, `loadFailed`), `isLoadingMore` e falha de ação.
  - A busca tem debounce de 300 ms no cubit, com um `searchGeneration` que descarta respostas atrasadas.
  - `refresh()` recomeça da página 0 com a mesma busca.
  - O mesmo cubit serve "Pendentes", "Ativos" e "Encerrados". A página só mostra o campo de busca quando `group == active && viewer == driver`.
- **`ContractsOverviewCubit`** (segmento do motorista e tela do responsável): pede `counts` e, em paralelo, a primeira página de `PENDING` e de `ACTIVE`, pulando o grupo com total zero. Os widgets da prévia recebem o `ContractViewer`, e as duas telas mostram as mesmas seções. No motorista, ele é provido no `app.dart` ao lado do `DriverNegotiationsCubit`, que guarda o segmento escolhido, para os dois viverem o mesmo tempo, e carregado na primeira vez que o segmento é escolhido. O `DriverNegotiationsCubit` continua dono só da escolha do segmento.
  No responsável, ele é criado com a rota e carregado ao abrir a tela.

**Alternativa rejeitada:** uma lista só "Em andamento" no responsável, com os pendentes e depois os ativos. Misturar os grupos deixava difícil ver o que pede ação, e pedia um cubit próprio para encadear as páginas dos dois grupos.

### D7 — Recarregar ao voltar

As telas aguardam o `Future` de `openContract` e da rota da tela de grupo, e chamam `refresh()` quando ele termina. Assim não é preciso outro canal de eventos.

### D8 — Navegação

`app.dart` ganha:

- `openContractGroup(context, group, viewer)`, que cria o `ContractGroupCubit` pelo `getIt` (`registerFactoryParam`);
- `openClientContracts(context)`.

O `client_home_tab.dart` passa a tratar `HomeShortcut.contracts` como trata `proposals`: um callback novo, `onContractsTapped`, ligado no shell do responsável.

## Risks / Trade-offs

- **[A stack `VAN-125/*` do back ainda está só local]** → as fases andam contra o contrato do spec do back com fakes nos testes. O teste no aparelho (R27a) usa o back local até a stack ser publicada. Se o contrato mudar no review do back, a mudança entra na branch da spec e a pilha é rebaseada.
- **[Ordem de ativos pelo nome da outra parte]** → no motorista, o título é o responsável, então a ordem A–Z aparece. No responsável, o título é o aluno e a ordem segue o motorista. Isso foi aceito porque o responsável tem poucos contratos.
- **[`closedAt` é a última atividade até a VAN-90]** → a linha de encerrado não mostra data, então isso não aparece para o usuário.
- **[Prévia corta a primeira página de 20]** → pede até 15 itens a mais do que mostra. É aceito em troca de uma forma só de chamar (D3).
- **[Debounce e respostas fora de ordem na busca]** → `searchGeneration` no cubit, coberto por teste com respostas trocadas de ordem.

## Migration Plan

Não há migração. As telas novas substituem dois "Em breve". A pilha mobile entra na `main` depois da stack `VAN-125/*` do back estar no ar no api.vanep.com.br. Antes disso, o segmento e o atalho chamariam uma rota que ainda não existe lá.
