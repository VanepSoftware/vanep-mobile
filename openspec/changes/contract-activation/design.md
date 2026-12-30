## Context

O motivo está no proposal.md. A API já manda o que as telas precisam:

- `ContractStatus.signed` e `active`, com `startsOn` e `endsOn`, no contrato e no item da lista;
- `contractedSlots` em `GET /api/clients/me/contract-readiness`;
- `withdrawalReason` nas duas visões da solicitação;
- `startsOn` em `GET /api/drivers/me/students`;
- `CONTRACTED_ELSEWHERE` como motivo de cancelamento.

O que o app já tem:

- agrupa `signed`, `active` e `suspended` juntos (`ContractListGroup.active`);
- abre os deeplinks de `/solicitacoes/` e `/contratos/`;
- chama a prontidão com todos os dependentes quando o pedido de orçamento abre (`LoadQuoteStudents`).

## Goals / Non-Goals

**Goals:**
- Derivar cada estado novo de campos que a API já manda, sem endpoint novo.
- Ter um dono só para cada regra: a trava do horário, a fase do contrato pela data e o motivo do encerramento (R06a).

**Non-Goals:**
- Recalcular regra que a API garante: ela continua recusando o envio, ativando e encerrando os contratos.
- Pedir campo novo à API.
- Mexer na ocupação.

## Decisions

### D1. A trava do horário é regra de domínio sobre a resposta da prontidão

- **Dado:** `ContractReadiness` ganha `contractedSlots`, uma lista de `ContractedSlot` com o token do dependente, o dia, o trecho e a data de fim.
- **Regra:** uma função pura em `client_proposals/domain` diz se um (dependente, dia, trecho) está travado numa data de início. Ele está travado quando existe um horário desse dependente, dia e trecho com `endsOn` na data de início ou depois.
- **Derivados da regra:**
  - o rascunho do pedido descarta os trechos travados;
  - o aluno sem trecho livre nos dias de escola fica *todo contratado*.
- **Estado:** o cubit do pedido continua dono do rascunho. Trocar a data de início recalcula a trava com a prontidão que ele já tem, sem nova chamada.
- **Alternativa descartada:** mandar `startsOn` à API. Custaria uma chamada a cada troca de data e não ganharia nada, porque a API confere de novo no envio.

### D2. O aviso do trecho travado é genérico

- **Texto:** a linha da R2a diz só que o trecho já possui contrato ("Ida já possui contrato.", "Volta já possui contrato.", ou "Ida e volta já possuem contrato."), sem o nome do motorista e sem a data de fim.
- **Na API:** a prontidão não manda o nome do motorista.
- **Sem aviso de renovação:** quando nenhum aluno pode ser escolhido (R2c), só "Enviar pedido" fica desativado. A data de início continua editável e, ao passar do fim do contrato, o aluno volta a ter a caixa.

### D3. Aluno indisponível perde a caixa de marcar

- **Quem é indisponível:** o aluno com cadastro incompleto e o todo contratado.
- **Layout:** os dois mantêm a coluna vazia da caixa, para os nomes continuarem alinhados, mas ficam sem a caixa.
  - O incompleto mantém a seta para completar o cadastro.
  - O todo contratado fica sem seta e mostra "Já possui contrato".
- **Ordem:** disponíveis primeiro, depois os indisponíveis, cada grupo por nome.
- **Mudança de estado:**
  - o aluno volta a ficar disponível, sem marcação, quando a data ou o cadastro mudam;
  - o aluno marcado que fica todo contratado é desmarcado.

### D4. O envio mantém o 422 genérico

- **Quando acontece:** `service_request.item.slot_taken` só aparece quando outra assinatura termina entre a abertura da tela e o envio.
- **O que a tela faz:** mostra a mensagem da API pelo feedback comum e recarrega os alunos, para as travas novas aparecerem.
- **`takenSlots`:** não é lido.

### D5. A fase do contrato pela data tem um dono só

- **Regra:** uma função em `contracts/domain` leva o contrato e a data de hoje a uma fase:
  - `upcoming`: `signed`, com início depois de hoje;
  - `startsToday`: `active` no dia do início;
  - `inForce`: `active` ou `suspended`;
  - `ended`: `ended`.
- **Quem lê:** o detalhe, o selo da lista do responsável e as seções da lista do motorista.
- **"Hoje":** vem do relógio que os cubits já recebem, então os testes fixam a data.
- **Atraso da varredura:** o `signed` com início já passado, que espera uma rodada da varredura da API, conta como `inForce` na tela.

### D5a. O turno do primeiro dia vem do próprio contrato

- **Texto do motorista (M6):** "<alunos> entra na rota da <turno> nesse dia", com o turno dos trechos do dia da semana do início.
- **Mais de um turno, ou nenhum trecho nesse dia:** a frase sai sem o turno ("<alunos> entra na rota nesse dia").
- **Linha do dia do início:** "Transporte de <alunos> iniciado hoje." aparece só para o responsável (R4); o motorista vê só "Em vigor" (M7). O canvas usa "do Pedro"; o app usa "de", que vale para qualquer nome sem precisar do gênero.

### D5b. As seções do motorista saem da primeira página

- **Por quê:** a API não separa os contratos em andamento pela fase, e a mudança não pede campo novo.
- **Regra:** a aba divide a primeira página do grupo (20) em "Início em breve" e "Em vigor" quando essa página tem o grupo inteiro. Um grupo maior fica numa seção só, "Em andamento", porque um contrato futuro de outra página não apareceria nem seria contado.
- **Selo:** "Início dd/MM" para os dois papéis, porque a lista do grupo inteiro não tem as seções.

### D6. "Em vigor" substitui "Ativo"

`contractStatusActive` passa a valer "Em vigor". É o rótulo único do status, usado pelo detalhe, pelas listas e pelas telas do dependente.

### D7. Os motivos de encerramento entram nos turnos que já existem

- **Responsável:** `ClientTurn` ganha `contractedElsewhere`, escolhido quando a solicitação está `withdrawn` com `CONTRACTED_ELSEWHERE`.
- **Rótulos:**
  - `accepted` passa a ser "Contratado";
  - `closedByClient` passa a ser "Cancelado";
  - `contractedElsewhere` é "Encerrado".
- **Motorista:** `DriverTurn.closed` continua. Uma função de rótulo do motorista escolhe o motivo pelo status e pelo `withdrawalReason`.
- **Seção "Encerradas":** a aba de negociações do motorista carrega a seção com `status=WITHDRAWN`, paginada como a lista aberta. Como no estudo, só as solicitações retiradas entram.

### D8. O contrato concorrente cancelado do responsável não nomeia o outro motorista

- **Por quê:** a API não diz à família qual contrato ficou, e não precisa, porque ela sabe.
- **Cartão:** "Contrato firmado com outro motorista", com "<alunos> já tem contrato assinado para os mesmos dias e trechos.".
- **Ação:** "Ver contratos" abre a lista de contratos.
- **Diferença do estudo:** o estudo trazia o nome do outro motorista.

### D9. "Rota de hoje" abre a Início

As telas Início do responsável e do motorista já mostram a rota do dia. "Acompanhar a rota de hoje" (responsável) e "Ver a rota de hoje" (motorista) trocam para a aba Início, sem tela nova.

### D10. Pushes e ocupação não mudam

- **Pushes:** os novos trazem deeplinks que o resolvedor já conhece. A lista de notificações é genérica, por título e corpo.
- **Ocupação:** as vagas do pedido já contam os contratos assinados na data de início (`seats-on-start-date`). O aluno de um contrato futuro com este motorista contar como "já na van" está certo para essas vagas.

### Phased delivery (R16–R23)
| Phase | Contents | Depends on | Parallel with |
|----|----------|------------|---------------|
| 1 | Trava dos horários no pedido de orçamento (R2, R2a, R2b, R2c) | — | 2, 4, 5 |
| 2 | Fase do contrato pela data e detalhe do contrato (R3, R4, R5, M6, M7, M9) | — | 1, 4, 5 |
| 3 | Listas de contratos e alunos da van (R6, M8, M5) | Phase 2 merged | 1, 4, 5 |
| 4 | Solicitações encerradas por outro contrato (R7, R9, R10, M1, M2, M3) | — | 1, 2, 3, 5 |
| 5 | Contrato concorrente cancelado (R8, M4) | — | 1, 2, 3, 4 |

## Risks / Trade-offs

- **A API sobe depois do app:** todo campo novo é opcional, então nada trava e nenhum rótulo novo aparece.
- **A data do aparelho difere da de Brasília perto da meia-noite:** só a tela muda por algumas horas (a contagem e o "iniciado hoje"). Quem decide o estado real é a API.
