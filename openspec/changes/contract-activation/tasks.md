## Phase 1 (branch name: [VAN-33/1-quote-slot-lock])
- [x] 1.1 Dados: `contractedSlots` no DTO da prontidão e `ContractedSlot` (dependente, dia, trecho, `endsOn`) em `ContractReadiness`, opcional e vazio quando ausente, com testes
- [x] 1.2 Domínio: trava do horário numa data de início e aluno todo contratado, com testes
- [x] 1.3 Cubit do pedido:
  - descartar os trechos travados do rascunho;
  - desmarcar o aluno todo contratado;
  - recalcular ao trocar a data de início;
  - recarregar os alunos no 422 `service_request.item.slot_taken`;
  - com testes
- [x] 1.4 Linhas do pedido (R2), com testes de widget:
  - sem caixa para o aluno incompleto e para o todo contratado;
  - "Já possui contrato", sem seta;
  - disponíveis primeiro, depois por nome
- [x] 1.5 Dias e trechos (R2a): cadeado no trecho travado e linha genérica "Ida/Volta já possui contrato."; "Enviar pedido" desativado sem aluno disponível (R2c); com testes de widget
- [x] 1.6 Rodar `make lint` e `make test`
- [x] 1.7 Teste manual no aparelho e abrir PR

## Phase 2 (branch name: [VAN-33/2-contract-term-detail])
- [ ] 2.1 Domínio: fase do contrato pela data (`upcoming`, `startsToday`, `inForce`, `ended`), a partir do status, do `startsOn` e de hoje, com testes
- [ ] 2.2 l10n: "Em vigor" como rótulo do status ativo e os textos novos do contrato
- [ ] 2.3 Visão do detalhe, com testes:
  - cartão de status e cartão de início para o futuro (contagem para o responsável, "entra na rota da <turno> nesse dia" para o motorista);
  - linha do dia do início (só o responsável);
  - aviso de encerrado por parte
- [ ] 2.4 Ações do detalhe, com testes de widget:
  - "Ver alunos da van" (motorista, futuro);
  - rota de hoje abrindo a Início (em vigor);
  - "Pedir novo orçamento" com o mesmo motorista (responsável, encerrado)
- [ ] 2.5 Rodar `make lint` e `make test`
- [ ] 2.6 Teste manual no aparelho e abrir PR

## Phase 3 (branch name: [VAN-33/3-contract-term-lists])
- [ ] 3.1 Lista de contratos do responsável: "Início dd/MM" para o contrato futuro no lugar de "Em vigor" (R6), com testes
- [ ] 3.2 Aba de contratos do motorista: seções "Início em breve" e "Em vigor", com a contagem (M8), com testes
- [ ] 3.3 Alunos da van (M5), com testes:
  - `startsOn` no DTO e na entidade;
  - seção "Início em breve" acima da rota, com "Início dd/MM"
- [ ] 3.4 Rodar `make lint` e `make test`
- [ ] 3.5 Teste manual no aparelho e abrir PR

## Phase 4 (branch name: [VAN-33/4-requests-closed-elsewhere])
- [ ] 4.1 Dados: `withdrawalReason` nos DTOs e nas entidades das duas visões da solicitação (opcional), com testes
- [ ] 4.2 Domínio: `ClientTurn.contractedElsewhere` e o motivo de encerramento do motorista pelo status e pelo `withdrawalReason`, com testes
- [ ] 4.3 Responsável: rótulos da lista de encerradas "Contratado", "Encerrado" e "Cancelado" (R7) e cabeçalhos do detalhe da solicitação (R9, R10), com testes de widget
- [ ] 4.4 Motorista: seção "Encerradas" carregando as solicitações `WITHDRAWN` (M1) e cabeçalhos do detalhe com "Ver negociações" (M2, M3), com testes
- [ ] 4.5 Rodar `make lint` e `make test`
- [ ] 4.6 Teste manual no aparelho e abrir PR

## Phase 5 (branch name: [VAN-33/5-competing-contract-cancelled])
- [ ] 5.1 Domínio: `ContractCancelReason.contractedElsewhere`, com testes
- [ ] 5.2 Visão do contrato cancelado (R8, M4), com testes:
  - motivo, etapa da assinatura e aviso por parte;
  - "Ver contratos" (responsável) e "Ver negociações" (motorista)
- [ ] 5.2a Proposta aceita pela situação do contrato: "Aguardando assinatura" nas abertas, abrindo o contrato; "Contratado", "Encerrado" ou "Cancelado" nas encerradas, com testes
- [ ] 5.3 Rodar `make lint` e `make test`
- [ ] 5.4 Teste manual no aparelho e abrir PR
