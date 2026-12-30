## Purpose

Cada parte vê, nas listas e nos detalhes, as solicitações e os contratos encerrados porque a família assinou com outro motorista, separados dos que a família cancelou.

## ADDED Requirements

### Requirement: Solicitações do responsável encerradas por outro contrato

Na lista de propostas encerradas e no detalhe, a solicitação do responsável SHALL mostrar:

| Situação | Lista | Detalhe |
|---|---|---|
| `WITHDRAWN` com `withdrawalReason` `CONTRACTED_ELSEWHERE` | "Encerrado" | "Pedido encerrado" com "Contrato firmado com outro motorista" |
| Retirada pela família | "Cancelado" | "Pedido cancelado" com "Pedido cancelado pela família" |
| Aceita, com o contrato cancelado porque outro foi assinado | "Encerrado" | — |
| Aceita, com o contrato cancelado por outro motivo | "Cancelado" | — |
| Aceita, com o contrato em qualquer outra situação | "Contratado" | — |

#### Scenario: Lista de encerradas depois da assinatura (R7)

- **WHEN** o responsável assinou com João Pedro Lima, a solicitação a Carlos Souza foi retirada e a família cancelou a de Marcos Teixeira
- **THEN** a lista de encerradas mostra João Pedro Lima "Contratado", Carlos Souza "Encerrado" e Marcos Teixeira "Cancelado"

#### Scenario: Duas propostas aceitas e uma assinada

- **WHEN** o responsável aceitou as propostas de João Pedro Lima e de Rita Alves para Pedro e assinou o contrato com João Pedro Lima
- **THEN** a lista de encerradas mostra João Pedro Lima "Contratado" e Rita Alves "Encerrado"

### Requirement: Proposta aceita aguardando assinatura fica nas abertas

A solicitação aceita cujo contrato aguarda as assinaturas:

- SHALL aparecer na aba "Abertas", na seção "Aguardando assinatura", acima de "Pendentes", e não nas "Encerradas";
- SHALL abrir o contrato ao ser tocada;
- SHALL contar no número da aba "Abertas";
- SHALL NOT contar no limite de solicitações abertas.

#### Scenario: Duas propostas aceitas antes da assinatura

- **WHEN** o responsável aceitou as propostas de João Pedro Lima e de Rita Alves para Pedro e nenhum contrato foi assinado
- **THEN** "Abertas" mostra os dois em "Aguardando assinatura", "Encerradas" não mostra nenhum, e tocar em Rita Alves abre o contrato dela

#### Scenario: Detalhe da solicitação retirada (R9)

- **WHEN** o responsável abre a solicitação a Carlos Souza
- **THEN** o cabeçalho mostra "Pedido encerrado" e "Contrato firmado com outro motorista", e a última proposta mostra "Encerrada"

### Requirement: Solicitações do motorista encerradas pela família

A aba de negociações do motorista SHALL listar as solicitações `WITHDRAWN` na seção "Encerradas":

- as retiradas, como "Contratou outro motorista" com "Encerrado";
- as canceladas pela família, como "Pedido cancelado pela família" com "Cancelado".

O detalhe da solicitação:

- SHALL mostrar "Pedido encerrado" com "A família contratou outro motorista", ou "Pedido cancelado" com "Pedido cancelado pela família";
- SHALL mostrar "Ver negociações";
- SHALL NOT mostrar o nome do outro motorista.

#### Scenario: Solicitação retirada na aba (M1)

- **WHEN** a família Oliveira assinou com outro motorista e a família Teles cancelou a solicitação
- **THEN** "Encerradas" lista "Família Oliveira · Contratou outro motorista · Encerrado" e "Família Teles · Pedido cancelado pela família · Cancelado"

#### Scenario: Push abre a solicitação retirada (M2)

- **WHEN** o motorista toca o push "Solicitação encerrada"
- **THEN** a solicitação abre com "Pedido encerrado" e "A família contratou outro motorista", e a proposta mostra "Encerrada"

### Requirement: Contrato concorrente cancelado

O contrato cancelado com o motivo `CONTRACTED_ELSEWHERE` SHALL mostrar "Contrato cancelado". Nas etapas da assinatura, SHALL mostrar:

- ao responsável, "Cancelado: contrato firmado com outro motorista";
- ao motorista, "Cancelado: a família contratou outro motorista".

O responsável SHALL ver:

- "Contrato firmado com outro motorista";
- "<alunos> já tem contrato assinado para os mesmos dias e trechos.";
- "Ver contratos", que abre a lista de contratos.

O motorista SHALL ver:

- "A família contratou outro motorista";
- "<responsável> assinou com outro motorista.";
- "Este contrato não vale para nenhuma das partes.";
- "A vaga na van continua livre.";
- "Ver negociações" e "Falar com a equipe Vanep".

#### Scenario: Família vê o contrato que perdeu (R8)

- **WHEN** o responsável abre o contrato com Rita Alves cancelado depois de assinar com João Pedro Lima
- **THEN** o cartão mostra "Contrato firmado com outro motorista" e "Pedro já tem contrato assinado para os mesmos dias e trechos.", e "Ver contratos" abre a lista de contratos

#### Scenario: Motorista vê o contrato cancelado (M4)

- **WHEN** o motorista abre o contrato com Maria Oliveira cancelado com `CONTRACTED_ELSEWHERE`
- **THEN** o cartão mostra "A família contratou outro motorista" e "Maria Oliveira assinou com outro motorista.", e a tela mostra "A vaga na van continua livre."

#### Scenario: Dado antigo sem motivo

- **WHEN** a solicitação vem sem `withdrawalReason`
- **THEN** a solicitação retirada aparece como cancelada pela família
