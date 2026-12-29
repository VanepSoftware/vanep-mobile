## Purpose

Define o card de entrada da renovação em lote no topo do segmento "Contratos" da aba Propostas do motorista (`11.1`).

## ADDED Requirements

### Requirement: O card de renovação aparece no topo quando há contratos elegíveis

No segmento `"Contratos"` do motorista (`ContractViewer.driver`), quando `GET /api/drivers/me/contract-renewals` retornar pelo menos 1 candidato (`candidates.length > 0`), o app SHALL exibir no topo um card com o título `"Renovação {year}"` e o subtítulo `"{n} contratos para renovar"` (singular para 1). Se não houver candidatos (`candidates.isEmpty`) ou se o carregamento de renovações falhar, o card SHALL ficar oculto.

#### Scenario: Motorista com 8 contratos para renovar e contratos em andamento

- **WHEN** o motorista abre `Propostas → Contratos` e há 8 candidatos para `2027`
- **THEN** o card `"Renovação 2027"` · `"8 contratos para renovar"` aparece acima da seção `"Pendentes"`

#### Scenario: Motorista sem contratos em andamento, mas com contrato encerrado elegível para renovar

- **WHEN** `counts` devolve `{pending: 0, active: 0, closed: 0}` mas há 2 candidatos elegíveis para renovação
- **THEN** o card `"Renovação {year}"` · `"2 contratos para renovar"` é exibido e a tela não mostra apenas o estado vazio

### Requirement: Tocar no card abre a renovação e recarrega ao voltar

Tocar no card SHALL navegar para `DriverContractRenewalPage`. Ao retornar dessa tela, o segmento SHALL recarregar contadores, prévias e candidatos de renovação.

#### Scenario: Volta após enviar renovações em lote

- **WHEN** o motorista envia as propostas na tela de renovação e retorna ao segmento `"Contratos"`
- **THEN** o segmento recarrega os dados e atualiza o card e as listas
