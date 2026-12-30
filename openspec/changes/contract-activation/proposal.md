## Why

A change do back `contract-activation` (vanep-api-java, VAN-33) faz quatro coisas:

- põe o contrato assinado em vigor no dia do início e o encerra no dia do fim;
- retira as negociações concorrentes quando um contrato é assinado;
- recusa o pedido para um horário que já tem contrato;
- devolve, na prontidão, os horários já contratados.

Nada disso aparece no app hoje:

- um contrato assinado que começa em fevereiro parece igual a um em vigor;
- o responsável monta um pedido que a API vai recusar;
- o pedido ou o contrato encerrado porque a família assinou com outro motorista não diz o motivo na tela.

As telas vêm do estudo "Estudo · Ativação (VAN-33)" do canvas "Vanep — Telas Mobile". Onde o estudo e a API discordam, a spec diz o que vale.

## What Changes

- **Pedido de orçamento trava os horários contratados (R2, R2a, R2b, R2c).** O app lê `contractedSlots` da prontidão que já chama e trava cada dia e trecho cujo contrato termina na data de início escolhida ou depois.
  - **Trecho travado (R2a):** fica com cadeado, com a linha genérica "Ida já possui contrato." (ou "Volta…", ou "Ida e volta já possuem contrato."), sem nome do motorista nem data.
  - **Aluno com todos os trechos travados (R2b):** mostra "Já possui contrato", sem caixa de marcar e sem seta, e não entra no pedido.
  - **Nenhum aluno disponível (R2c):** "Enviar pedido" fica desativado; a data de início continua editável.
  - **Trocar a data de início** recalcula a trava sem nova chamada.
  - **Aluno com cadastro incompleto** também perde a caixa de marcar e mantém a seta para completar.
  - **Ordem dos alunos:** disponíveis primeiro, depois os indisponíveis, cada grupo em ordem alfabética.
  - **422 `service_request.item.slot_taken`:** mostra a mensagem da API e recarrega os alunos.
- **Contrato pelas datas (R3, R4, R5, M6, M7, M9).**
  - **Assinado com início futuro:** título "Contrato assinado!" e cartão de início com a data, "Início do transporte", o dia da semana e "Faltam N dias". O motorista vê "<alunos> entra na rota da <turno> nesse dia" no lugar da contagem.
  - **Em vigor:** "Em vigor" substitui "Ativo" em todo o app. No dia do início o cartão do responsável acrescenta "Transporte de <alunos> iniciado hoje.". O contrato oferece a rota de hoje.
  - **Encerrado:** "Contrato encerrado · Terminou em <data>.", com o aviso de que o aluno saiu da rota. O responsável ganha "Pedir novo orçamento" com o mesmo motorista.
- **Listas.**
  - **Contratos do responsável (R6):** o contrato assinado que ainda não começou mostra "Início dd/MM" no lugar de "Em vigor".
  - **Contratos do motorista (M8):** o grupo em andamento se divide em "Início em breve" (assinados, com a data de início) e "Em vigor".
  - **Alunos da van (M5):** os alunos com início futuro vão para a seção "Início em breve", com "Início dd/MM", acima dos alunos da rota.
- **Negociações encerradas por outro contrato (R7, R9, R10, M1, M2, M3).** As visões da solicitação leem `withdrawalReason`.
  - **Responsável, na lista:**
    - "Encerrado": a solicitação retirada porque a família assinou com outro motorista;
    - "Cancelado": a que a família cancelou;
    - "Contratado": a aceita.
  - **Responsável, no detalhe:**
    - "Pedido encerrado · Contrato firmado com outro motorista";
    - "Pedido cancelado · Pedido cancelado pela família".
  - **Motorista, na aba de negociações:** ganha a seção "Encerradas" com as solicitações retiradas:
    - "Contratou outro motorista · Encerrado";
    - "Pedido cancelado pela família · Cancelado".
  - **Motorista, no detalhe:**
    - "Pedido encerrado · A família contratou outro motorista", ou "Pedido cancelado · Pedido cancelado pela família";
    - em ambos os casos, com "Ver negociações".
- **Contrato concorrente cancelado (R8, M4).** O contrato cancelado lê o motivo novo `CONTRACTED_ELSEWHERE`.
  - **Responsável:** "Contrato firmado com outro motorista", "<alunos> já tem contrato assinado para os mesmos dias e trechos." e "Ver contratos".
  - **Motorista:**
    - "A família contratou outro motorista";
    - "<responsável> assinou com outro motorista.";
    - "A vaga na van continua livre.";
    - "Ver negociações" e "Falar com a equipe Vanep".
- **Pushes.** `SERVICE_REQUEST_WITHDRAWN` e `CONTRACT_STARTED` trazem deeplinks para `/solicitacoes/{token}` e `/contratos/{token}`, que o app já abre. O push do contrato cancelado mantém a rota. Não há mudança no app.

## Capabilities

### New Capabilities
- `quote-request-slot-lock`: como o pedido de orçamento trava os horários contratados e ordena os alunos.
- `contract-term-display`: como o contrato mostra que começa depois, está em vigor ou terminou, no detalhe e nas listas.
- `competing-negotiation-display`: como cada parte vê as solicitações e os contratos encerrados porque a família assinou com outro motorista.

### Modified Capabilities
Nenhuma.

## Impact

- **Módulos:** `contract_readiness`, `client_proposals`, `negotiations`, `driver_proposals`, `contracts`, `driver_van_students` e `lib/l10n`.
- **Campos da API lidos, todos novos e opcionais:**
  - `contractedSlots` na prontidão (`dependentToken`, `weekday`, `leg`, `endsOn`);
  - `withdrawalReason` nas duas visões da solicitação;
  - `startsOn` nos alunos do motorista;
  - `CONTRACTED_ELSEWHERE` como motivo de cancelamento do contrato.
- **Compatibilidade:** sem esses campos o app continua funcionando, sem travar nada e sem os rótulos novos.
- **Depende de:** as fases do back da `contract-activation` (VAN-33). O app pode entrar antes ou depois delas.
- **Fora do escopo:**
  - a ocupação por data (VAN-127, já na `seats-on-start-date`);
  - a renovação, o aditivo e a rescisão (fase 8);
  - as mensagens tipadas do chat (fase 6).
