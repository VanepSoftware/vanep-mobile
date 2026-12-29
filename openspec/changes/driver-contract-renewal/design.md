# Design: Renovação em lote do motorista (`driver-contract-renewal`)

## Context

O módulo `contracts` já concentra a listagem (`ContractsOverviewCubit`, `ContractsOverviewSection`), o detalhe (`ContractDetailCubit`, `ContractDetailPage`, `buildContractDetailView`, `contractSignatureLinesOf`) e os clientes HTTP de contratos. Os componentes de UI obrigatórios já existem em `lib/core/ui/`: `VanepCard`, `VanepFilterChip`, `VanepTextField`, `VanepPrimaryButton`, `VanepCheckboxTile`, `VanepIllustration` (com `DarkIllustrationColors`), `VanepSection`, `VanepErrorView` e `VanepFeedback`.

## Goals / Non-Goals

**Goals:**

- Fonte única para o cálculo de prévia no app (`renewal_pricing.dart`, R06a), espelhando exatamente o arredondamento `HALF_UP` do back em aritmética inteira (sem `double`).
- Entrega em **3 PRs empilhadas** sobre `origin/staging` (conforme combinado com o time: Spec → Domínio → Dados + Apresentação), mantendo cada PR dentro de ~600 linhas produtivas e ≤ 10 arquivos novos.
- Zero dados simulados ou inventados (R40b / R06a): tudo vem das rotas reais da change `contract-renewal`.

**Non-Goals:**

- Inventar valor líquido em *"Você recebe"* na `11.4`.
- Alterar os rótulos das linhas de contratos ativos da `11.1` (decisão mantida da `VAN-63`).

## Decisions

### D1 — Tipos de domínio em `contracts/domain/`

- `RenewalAdjustmentType` (`ipca`, `keep`, `custom`), com `apiName` (`IPCA`, `KEEP`, `CUSTOM`).
- `ContractRenewalCandidate` (entidade abstrata):
  - `contractToken`, `title` (nomes dos alunos formatados pelo back ou `dependentNames`), `clientName`, `currentMonthlyCents` (ou `currentMonthlyReais` inteiro), `installments`, `nextStartsOn`, `nextEndsOn`.
- `DriverContractRenewals` (value object): `year`, `ipcaBasisPoints` (`int?` em centésimos de ponto percentual, ex.: `450` = `4,50%`), `candidates`.
- `ContractRenewalInfo` (entidade abstrata em `Contract.renewal`): `previousInstallmentAmountCents`, `adjustmentType`, `adjustmentRateBasisPoints`, `acceptedAt`.
- `ContractRenewalFailure`: `ipcaUnavailable`, `invalidCustomRate`, `ineligibleContract`, `network`, `forbidden`, `unexpected`.

### D2 — Regra pura de prévia (`renewal_pricing.dart`, R06a)

- Para evitar imprecisão de ponto flutuante, todas as taxas trafegam em **basis points** (`1% = 100`, `4,5% = 450`, `0,1% = 10`, `30,0% = 3000`).
- Cálculo do novo valor mensal em reais inteiros (idêntico ao `HALF_UP` do back):
  - `newReais = ((currentReais * (10000 + basisPoints)) + 5000) ~/ 10000`
  - `monthlyGainReais = newReais - currentReais`
- Parse/validação da entrada `"Outro"`: aceita vírgula ou ponto, 1 casa decimal, entre `0,1` e `30,0` (`10 <= bps <= 3000`, múltiplo de `10`). Fora disso retorna `null` (botão `"Enviar"` desabilitado e erro no campo quando editado).

### D3 — Repositório e use cases

`ContractRepository` recebe:

- `findDriverContractRenewals()` → `Future<Result<ContractRenewalFailure, DriverContractRenewals>>`
- `sendDriverContractRenewals({required RenewalAdjustmentType adjustmentType, int? customRateBasisPoints, required List<String> contractTokens})` → `Future<Result<ContractRenewalFailure, int>>` (quantidade enviada)

Use cases: `LoadDriverContractRenewals` e `SendDriverContractRenewals`.

### D4 — Card de entrada na `11.1` (`ContractsOverviewCubit`)

- `ContractsOverviewCubit` recebe `LoadDriverContractRenewals? loadDriverContractRenewals` (ou `ContractViewer` para só buscar quando `viewer == ContractViewer.driver`).
- Em `loadOverview()`, quando `viewer == ContractViewer.driver`, busca `loadDriverContractRenewals()` em paralelo com `countMyContracts()`. Se a chamada de renovações falhar isoladamente, não derruba as listas existentes (mantém `renewals: null`); se retornar candidatos, `ContractsOverviewSection` **não** cai em `VanepEmptyMessage` mesmo com `counts.isEmpty`.
- O card `"Renovação {year}"` (`"{n} contratos para renovar"`) aparece no topo do segmento; ao tocar, abre `DriverContractRenewalPage` e ao voltar chama `cubit.load()` para atualizar contadores, listas e candidatos.

### D5 — Tela `11.2` / `11.3` (`DriverContractRenewalCubit` + `DriverContractRenewalPage`)

- **Estado inicial:** todos os candidatos marcados, `selectedType` = `ipca` quando `ipcaBasisPoints != null` (senão `keep`), `isExpanded = false`.
- **Lista colapsada:** quando `candidates.length > 5 && !isExpanded`, exibe os 5 primeiros e o botão `"Mais {n} contratos"` (`n = candidates.length - 5`). Ao tocar, `isExpanded = true` (`11.3`).
- **Chips e `"Outro"`:** usa `VanepFilterChip` (`IPCA {rate}%` se disponível, `Manter`, `Outro`). Quando `selectedType == custom`, exibe logo abaixo dos chips o `VanepTextField` numérico (`"Percentual de reajuste (%)"`) atualizando a prévia a cada digitação.
- **Envio:** desabilitado se `selectedTokens.isEmpty` ou (`custom` com taxa inválida) ou `isSending`.
  - Sucesso (`Ok`): fecha a tela retornando `true` e mostra feedback de sucesso no segmento.
  - `409 ineligibleContract`: recarrega a lista de candidatos e mostra aviso informativo.
  - Rede/inesperado: mostra snackbar de erro mantendo seleção atual.
- **Ilustração:** `assets/illustrations/contract_renewal.svg` usando as cores da paleta (`#C6DCF5`, `#8FBBEE`, `#022856`, `#FFD45A`, `#card-outline`) compatíveis com `DarkIllustrationColors`.

### D6 — Detalhe do contrato renovado (`11.4` em `ContractDetailPage`)

- `ContractDto` lê o campo opcional `renewal` (`ContractRenewalInfoDto`) e preenche `Contract.renewal`.
- Em `contract_signature_view.dart`: quando `contract.renewal != null`, a linha do responsável é precedida por `"Renovação aceita"` (marcada como concluída com a data `acceptedAt`) e a lista inclui `"Novo contrato"` no final (com `startsOn`).
- Em `contract_detail_view.dart` (`ContractDetailView`): expõe `ContractRenewalDiffView? renewalDiff` quando `contract.renewal != null`, contendo `previousValueFormatted`, `newValueFormatted` e `adjustmentNote` (ex.: `"Reajuste de 4,5%, pelo IPCA."`, `"Sem reajuste (valor mantido)."` ou `"Reajuste de X%."`), renderizado na seção **"O que muda"** logo após `Assinaturas`.

### D7 — Entrega em 3 PRs empilhadas sobre `origin/staging`

```
origin/staging ──► PR 1: Spec (openspec/changes/driver-contract-renewal/)
                      │
                      ▼
                   PR 2: Domain (entidades, VOs, renewal_pricing, repo contract, use cases + testes)
                      │
                      ▼
                   PR 3: Data + UI (DTOs, datasource, DI, SVG, card 11.1, tela 11.2/11.3, 11.4, l10n + testes)
```

| Phase | Contents | Depends on | Parallel with |
|---|---|---|---|
| **PR 1** (`feat/VAN-65-spec-driver-renewal`) | `openspec/changes/driver-contract-renewal/` (7 arquivos) | API PR 1 | API PR 2 |
| **PR 2** (`feat/VAN-65-renewal-domain`) | `RenewalAdjustmentType`, `ContractRenewalCandidate`, `DriverContractRenewals`, `ContractRenewalInfo`, `ContractRenewalFailure`, `renewal_pricing.dart`, extensão de `Contract`/`ContractRepository`, `LoadDriverContractRenewals`, `SendDriverContractRenewals` e testes unitários (≤ 10 arquivos novos, ~300 linhas produtivas) | PR 1 merged | API PR 2, API PR 3 |
| **PR 3** (`feat/VAN-65-renewal-screen`) | `Environment`, DTOs (`freezed`), datasource/repo impl, `ContractsOverviewCubit` + card `11.1`, `DriverContractRenewalCubit` + `DriverContractRenewalPage` (`11.2`/`11.3`), `contract_renewal.svg`, adaptação `11.4` em `ContractDetailView`/`ContractDetailPage`, `app.dart`, `l10n`, testes unitários/cubit/widget (≤ 10 arquivos novos, ≤ 600 linhas produtivas) | PR 2 + API PR 3 (ou API local) | — |

> Caso a PR 3 se aproxime do teto de 10 arquivos novos ou 600 linhas produtivas, consolidamos widgets auxiliares dentro de arquivos de apresentação existentes (`contracts_overview_widgets.dart`, `driver_contract_renewal_widgets.dart`) antes de iniciar a codificação.
