## Purpose

O contrato mostra, no detalhe e nas listas, se começa depois, está em vigor ou terminou, a partir do status e das datas que a API manda.

## ADDED Requirements

### Requirement: Contrato assinado com início futuro

O contrato `SIGNED` com data de início depois de hoje SHALL mostrar:

- o título "Contrato assinado!", sem repetir a data de início;
- um cartão de início com o mês e o dia, "Início do transporte" e o dia da semana com a data.

Cada parte SHALL ver ainda:

- **Responsável:** "Faltam N dias".
- **Motorista:** "<alunos> entra na rota da <turno> nesse dia" no lugar da contagem, com o turno dos trechos do dia do início (sem o turno quando há mais de um), e "Ver alunos da van".

#### Scenario: Responsável vê o contrato assinado em dezembro (R3)

- **WHEN** em 20/12/2026 o responsável abre um contrato assinado com início em 1º fev 2027
- **THEN** a página mostra "Contrato assinado!", sem "Início em 1º de fevereiro de 2027.", e o cartão de início mostra "fev", "1", "Início do transporte", "Segunda, 1º de fevereiro" e "Faltam 43 dias"

#### Scenario: Motorista vê o mesmo contrato (M6)

- **WHEN** o motorista abre o mesmo contrato
- **THEN** o cartão de início mostra "Pedro entra na rota da manhã nesse dia" e o contrato oferece "Ver alunos da van"

### Requirement: Contrato em vigor

O contrato `ACTIVE` ou `SUSPENDED` SHALL usar o rótulo "Em vigor" para o status ativo em todo lugar onde o status aparece.

- No dia do início, o cartão de status do responsável SHALL acrescentar "Transporte de <alunos> iniciado hoje."; o do motorista SHALL mostrar só "Em vigor".
- O contrato SHALL oferecer "Acompanhar a rota de hoje" ao responsável e "Ver a rota de hoje" ao motorista, que abrem a Início.

#### Scenario: Dia do início (R4)

- **WHEN** o responsável abre o contrato do Pedro em 1º fev 2027, dia do início
- **THEN** o cartão mostra "Em vigor" e "Transporte de Pedro iniciado hoje.", e "Acompanhar a rota de hoje" abre a Início

#### Scenario: Motorista no dia do início (M7)

- **WHEN** o motorista abre o contrato do Pedro em 1º fev 2027
- **THEN** o cartão mostra "Em vigor" sem a linha do início, e "Ver a rota de hoje" abre a Início

#### Scenario: Um dia depois

- **WHEN** o responsável abre o mesmo contrato em 10 fev 2027
- **THEN** o cartão mostra "Em vigor" sem a linha do início

### Requirement: Contrato encerrado

O contrato `ENDED` SHALL mostrar "Contrato encerrado" com "Terminou em <data de fim>." e um aviso de que os alunos saíram da rota.

- **Responsável:** SHALL ver "<alunos> saiu da rota de <motorista>. Horários disponíveis para um novo contrato." e "Pedir novo orçamento", que abre o pedido de orçamento com o mesmo motorista.
- **Motorista:** SHALL ver "<alunos> saiu da rota e da lista de alunos da van.".

#### Scenario: Responsável depois do fim (R5)

- **WHEN** o responsável abre o contrato do Pedro depois de 17/12/2027
- **THEN** o cartão mostra "Contrato encerrado" e "Terminou em 17 de dezembro de 2027.", e "Pedir novo orçamento" abre o pedido para João Pedro Lima

#### Scenario: Motorista depois do fim (M9)

- **WHEN** o motorista abre o mesmo contrato
- **THEN** o aviso diz "Pedro saiu da rota e da lista de alunos da van."

### Requirement: Listas de contratos pela fase

- **Lista do responsável:** o contrato assinado que ainda não começou SHALL mostrar "Início dd/MM" no lugar de "Em vigor".
- **Aba de contratos do motorista:** os contratos em andamento SHALL se dividir em duas seções, cada uma com a contagem:
  - "Início em breve": assinados, sem ter começado, com "Início dd/MM";
  - "Em vigor".
- **Grupo maior que uma página:** a aba do motorista SHALL manter uma seção só, "Em andamento", com o total e "Ver todos".

#### Scenario: Lista do responsável (R6)

- **WHEN** o responsável tem o contrato do Pedro com início em 01/02 e o da Ana em vigor
- **THEN** "Em andamento" mostra Pedro com "Início 01/02" e Ana com "Em vigor"

#### Scenario: Aba do motorista (M8)

- **WHEN** o motorista tem dois contratos com início em 01/02 e 08/02 e três em vigor
- **THEN** a aba mostra "Início em breve" com 2 linhas e as datas, e "Em vigor" com 3 linhas

#### Scenario: Aba do motorista com muitos contratos

- **WHEN** o motorista tem 25 contratos em andamento
- **THEN** a aba mostra uma seção "Em andamento" com 25 e "Ver todos os 25 em andamento"

### Requirement: Alunos da van com início futuro

Na lista de alunos da van, o aluno com `startsOn` depois de hoje:

- SHALL aparecer na seção "Início em breve", acima dos alunos da rota, com "Início dd/MM";
- SHALL NOT contar na seção da rota.

#### Scenario: Aluno assinado para fevereiro (M5)

- **WHEN** o contrato do Pedro começa em 01/02 e hoje é 20/12
- **THEN** "Início em breve" lista Pedro com "Colégio Delta" e "Início 01/02", e "Na rota" não o conta

#### Scenario: API sem startsOn

- **WHEN** os alunos vêm sem `startsOn`
- **THEN** todos os alunos aparecem na rota, como antes
