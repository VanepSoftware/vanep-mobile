# Proposal: Renovação em lote do motorista (`VAN-65`)

## Why

O segmento "Contratos" da aba Propostas do motorista (VAN-63, `contract-listings`) deixou o card `"Renovação 2027"` e o fluxo de renovação fora de escopo. Com as rotas reais da change `contract-renewal` na API (`GET/POST /api/drivers/me/contract-renewals` e `ContractResponseDTO.renewal`), a **VAN-65** entrega o fluxo completo do motorista sem mocks: o card de entrada (`11.1`), a tela de renovação em lote (`11.2` e `11.3`) e os detalhes do contrato renovado para assinatura (`11.4`).

## What Changes

- **Card de entrada (`11.1`):**
  - No topo do segmento `"Contratos"` do motorista (`ContractsOverviewSection`), exibe o card `"Renovação {ano}"` com subtítulo `"{n} contratos para renovar"` sempre que `candidates.isNotEmpty`, mesmo que o motorista não tenha contratos em andamento.
- **Tela `"Renovação {ano}"` (`11.2` e `11.3`):**
  - Ilustração dedicada (`assets/illustrations/contract_renewal.svg`) e card de impacto mensal (`"+ R$ {valor}/mês"` + subtítulo do reajuste aplicado nos contratos marcados);
  - Seletor de reajuste com chips `IPCA {taxa}%` (exibido quando `ipcaRate != null`), `Manter` e `Outro`;
  - Ao selecionar `Outro`, exibe campo numérico inline de percentual (`"Percentual de reajuste (%)"`, aceitando `0,1` a `30,0`, 1 casa decimal) logo abaixo dos chips, recalculando a prévia em tempo real;
  - Lista de contratos com checkbox, nome dos alunos, `"Hoje R$ {atual}"`, novo valor à direita, alternância `"Desmarcar todos"` / `"Marcar todos"`, colapso inicial em 5 itens com `"Mais {n} contratos"` (`11.2` → `11.3`);
  - Aviso `"Cada família tem 7 dias para aceitar."` e botão fixo `"Enviar {n} propostas"` (desabilitado quando 0 selecionados ou taxa `"Outro"` inválida).
- **Detalhe do contrato renovado (`11.4` em `ContractDetailPage`):**
  - Quando `contract.renewal != null`, exibe as etapas `"Renovação aceita"` (com a data de aceite) e `"Novo contrato"` (com a data de início) no bloco `Assinaturas`, e a seção **"O que muda"** (`"Valor: R$ {anterior} → R$ {novo}"` + nota explicativa do reajuste aplicado).

**Fora de escopo:**

- Linha `"Você recebe"` na seção `"O que muda"` (`11.4`): a API não possui taxa/comissão da plataforma; nenhum valor sem fonte no back é inventado (R06a).
- Telas do responsável para aceitar ou recusar a proposta de renovação (outra issue).

## Capabilities

### New Capabilities

- `driver-renewal-entry-card`: card `"Renovação {ano}"` no segmento Contratos do motorista (`11.1`) e recarga ao voltar da renovação.
- `driver-batch-renewal-screen`: tela `"Renovação {ano}"` (`11.2` e `11.3`), chips `IPCA`/`Manter`/`Outro`, prévia de valores `HALF_UP`, colapso em 5 itens e envio em lote.
- `renewed-contract-detail`: bloco `"O que muda"` e etapas `"Renovação aceita"` / `"Novo contrato"` em `ContractDetailPage` (`11.4`).

### Modified Capabilities

<!-- Nenhuma alteração em specs arquivados; extensão incremental de contracts. -->

## Impact

- **Módulo `contracts`:** domínio (entidades, VOs, `renewal_pricing.dart`, `ContractRepository`, use cases), dados (`Environment`, DTOs, datasource, repositório) e apresentação (`ContractsOverviewCubit`, `DriverContractRenewalCubit`, `DriverContractRenewalPage`, `buildContractDetailView`).
- **Design system / UI:** `VanepIllustrationAsset.contractRenewal` + `assets/illustrations/contract_renewal.svg`.
- **Navegação e i18n:** `lib/app.dart`, `lib/l10n/app_pt.arb` e `lib/l10n/app_en.arb`.
- **Dependência:** change `contract-renewal` no `vanep-api-java` (ou back local para validação no emulador, R27a).
- **Issue:** **VAN-65**.
