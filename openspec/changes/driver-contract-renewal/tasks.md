# Tasks: Renovação em lote do motorista (`driver-contract-renewal` · `VAN-65`)

> Entrega dividida em **3 PRs empilhadas** sobre `origin/staging`:
> `origin/staging ─ PR 1 (spec) ─ PR 2 (domínio) ─ PR 3 (dados + telas 11.1–11.4)`

## Phase 1 — Spec (`feat/VAN-65-spec-driver-renewal`)

- [x] 1.1 Criar branch `feat/VAN-65-spec-driver-renewal` a partir de `origin/staging` com `openspec/changes/driver-contract-renewal/`
- [ ] 1.2 Aprovação e merge da PR 1 antes de iniciar a Phase 2

## Phase 2 — Domínio (`feat/VAN-65-renewal-domain`)

> Goal: Entidades e VOs de renovação, cálculo puro `renewal_pricing.dart` (`HALF_UP` em basis points), extensão de `Contract` e `ContractRepository`, use cases `LoadDriverContractRenewals` e `SendDriverContractRenewals` e testes unitários.
> Depends on: PR 1 merged | Parallel with: API PR 2, API PR 3
> Order: test → value objects/entities → pure pricing rules → repository contract → use cases

- [ ] 2.1 Criar branch `feat/VAN-65-renewal-domain` a partir de `feat/VAN-65-spec-driver-renewal`
- [ ] 2.2 Escrever testes unitários primeiro para `renewal_pricing.dart` (cálculo `HALF_UP` com os 8 contratos dos prints somando `+187`, `Manter`, validação de `Outro` de `0,1%` a `30,0%` com 1 casa decimal) e para `LoadDriverContractRenewals` / `SendDriverContractRenewals` contra fake de `ContractRepository`
- [ ] 2.3 Implementar `RenewalAdjustmentType`, `ContractRenewalCandidate`, `DriverContractRenewals`, `ContractRenewalInfo`, `ContractRenewalFailure`, `renewal_pricing.dart`, extensão de `Contract` / `ContractRepository` e os dois use cases
- [ ] 2.4 Atualizar fakes de `ContractRepository` em `test/` e rodar `make lint` e `make test`; parar para revisão (R27a) antes de commitar/abrir PR 2

## Phase 3 — Dados e Apresentação (`feat/VAN-65-renewal-screen`)

> Goal: DTOs (`freezed`), endpoints em `Environment`, datasource/repositório, `ContractsOverviewCubit` + card `11.1`, `DriverContractRenewalCubit` + `DriverContractRenewalPage` (`11.2`/`11.3`), ilustração `contract_renewal.svg`, adaptação `11.4` em `ContractDetailView`/`ContractDetailPage`, rotas em `app.dart`, textos pt/en e testes de cubit/widget.
> Depends on: PR 2 merged + API PR 3 (ou API local para teste no emulador)
> Order: test → DTOs/codegen → datasource/repo → cubit → widgets/pages → l10n/routes

- [ ] 3.1 Criar branch `feat/VAN-65-renewal-screen` a partir de `feat/VAN-65-renewal-domain`
- [ ] 3.2 Escrever testes primeiro para:
  - `Environment` (`driverContractRenewalsEndpoint`) e DTOs (`DriverContractRenewalsDto.fromJson`, `ContractDto` com `renewal`)
  - `ContractRepositoryImpl` (200, 201, 403, 409, 422, erro de rede)
  - `DriverContractRenewalCubit` (`bloc_test`: carga com/sem IPCA, troca de chip, `Outro` válido/inválido, marcar/desmarcar, expandir lista, envio `201` e `409`)
  - `ContractsOverviewCubit` e widgets `11.1` (card visível quando há candidatos, oculto quando vazio, sem estado vazio quando há renovação), `11.2`/`11.3` (colapso 5 + expansão + campo `Outro`) e `11.4` (`O que muda` e `Renovação aceita`)
- [ ] 3.3 Implementar DTOs (`freezed`), `build_runner`, endpoints em `Environment`, datasource, `ContractRepositoryImpl` e DI em `contracts_container.dart`
- [ ] 3.4 Adicionar `assets/illustrations/contract_renewal.svg` compatível com `DarkIllustrationColors` e `VanepIllustrationAsset.contractRenewal`
- [ ] 3.5 Implementar `ContractsOverviewCubit` + card na `11.1`, `DriverContractRenewalCubit` + `DriverContractRenewalPage` (`11.2`/`11.3`), `ContractDetailView`/`ContractDetailPage` (`11.4`), `app.dart` e `app_pt.arb` / `app_en.arb`
- [ ] 3.6 Rodar `make lint` e `make test`; parar para validação manual no emulador/aparelho contra a API real local (R27a) e captura de mídia (R13a) antes de commitar/abrir PR 3
