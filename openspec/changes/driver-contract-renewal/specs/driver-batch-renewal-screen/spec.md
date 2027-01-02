## Purpose

Define a tela `"Renovação {year}"` (`11.2` e `11.3`) onde o motorista escolhe o reajuste (`IPCA`, `Manter` ou `Outro`), seleciona os contratos e envia as propostas de renovação em lote.

## ADDED Requirements

### Requirement: A tela exibe resumo de impacto, seletor de reajuste e lista com seleção

Ao abrir `DriverContractRenewalPage`, todos os candidatos elegíveis SHALL iniciar marcados. O card superior SHALL mostrar `"+ R$ {ganho}/mês"` (ou `"R$ 0/mês"` quando mantido/zerado) e o subtítulo descrevendo o reajuste e a quantidade de contratos marcados.

Os chips de reajuste SHALL oferecer:
- `IPCA {taxa}%`, exibido somente quando `ipcaRate != null` (selecionado por padrão quando disponível);
- `Manter` (selecionado por padrão quando `ipcaRate == null`);
- `Outro`.

#### Scenario: Abertura com IPCA 4,5% disponível e 8 contratos selecionados

- **WHEN** a tela abre com `ipcaRate = 4.50` e os 8 contratos dos prints (`620, 870, 640, 350, 340, 450, 480, 400`)
- **THEN** o chip `"IPCA 4,5%"` inicia selecionado, os 8 contratos iniciam marcados e o card mostra `"+ R$ 187/mês"` e `"Reajuste de 4,5% em 8 contratos."`

### Requirement: O chip Outro exibe campo numérico inline e recalcula a prévia

Quando `Outro` estiver selecionado, a tela SHALL exibir logo abaixo dos chips o campo `"Percentual de reajuste (%)"`. Taxas válidas entre `0,1` e `30,0` (1 casa decimal) SHALL recalcular imediatamente os novos valores de cada linha e o total do card usando arredondamento `HALF_UP` para reais inteiros. Valores fora do intervalo ou inválidos SHALL mostrar mensagem de validação e desabilitar o botão de envio.

#### Scenario: Motorista informa 6% em Outro

- **WHEN** o motorista toca em `"Outro"` e digita `"6"`
- **THEN** o valor de um contrato de `R$ 350` é atualizado na prévia para `R$ 371` e o botão `"Enviar"` permanece habilitado

### Requirement: Lista colapsa após 5 contratos e alterna seleção em massa

Quando houver mais de 5 contratos e a lista não tiver sido expandida (`11.2`), SHALL mostrar apenas os 5 primeiros itens seguidos do botão `"Mais {n} contratos"`, que ao ser tocado expande toda a lista (`11.3`). O cabeçalho da lista SHALL oferecer `"Desmarcar todos"` quando todos estiverem marcados e `"Marcar todos"` caso contrário.

#### Scenario: Lista com 8 contratos inicia colapsada e expande ao tocar em Mais 3 contratos

- **WHEN** há 8 candidatos
- **THEN** inicialmente apenas 5 linhas e `"Mais 3 contratos"` são exibidos
- **AND** ao tocar em `"Mais 3 contratos"`, todos os 8 itens ficam visíveis

### Requirement: Envio em lote exige ao menos 1 contrato e trata erros do back

O rodapé fixo SHALL mostrar `"Cada família tem 7 dias para aceitar."` e o botão `"Enviar {n} propostas"` (desabilitado quando `n == 0` ou taxa `"Outro"` inválida). Em sucesso, a tela fecha com feedback positivo. Em `409` (`ineligibleContract`), a tela recarrega a lista de candidatos e exibe aviso; em erro de rede, mantém a seleção atual e exibe feedback de erro.

#### Scenario: Envio com sucesso fecha a tela com confirmação

- **WHEN** o motorista toca em `"Enviar 8 propostas"` e a API responde `201`
- **THEN** a tela fecha e exibe mensagem de sucesso no envio das propostas de renovação
