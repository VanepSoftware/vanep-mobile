## Purpose

O pedido de orçamento trava os dias e trechos que o aluno já tem contratados e ordena os alunos por disponibilidade, para o responsável não montar um pedido que a API vai recusar.

## ADDED Requirements

### Requirement: Horários contratados ficam travados no pedido

O pedido de orçamento SHALL travar cada (dia, trecho) de um aluno que a prontidão lista em `contractedSlots` com `endsOn` na data de início escolhida ou depois.

- O trecho travado SHALL NOT poder ser marcado nem ir no pedido.
- Nos dias e trechos do aluno (R2a), o trecho travado SHALL mostrar um cadeado.
- A tela SHALL mostrar uma linha genérica, sem o nome do motorista e sem data:
  - "Ida já possui contrato.";
  - "Volta já possui contrato.";
  - ou "Ida e volta já possuem contrato.".

#### Scenario: Ida já contratada

- **WHEN** Pedro tem a ida de segunda a sexta contratada até 17/12/2027, e o responsável pede orçamento a Carlos Souza com início em 1º fev 2027
- **THEN** nos dias e trechos do Pedro toda Ida mostra cadeado e só a Volta pode ser marcada
- **AND** a tela mostra "Ida já possui contrato."

#### Scenario: Início depois do fim do contrato

- **WHEN** o responsável troca a data de início para 1º fev 2028
- **THEN** a Ida do Pedro deixa de ficar travada, sem nova chamada à API

#### Scenario: API sem horários contratados

- **WHEN** a resposta da prontidão não traz `contractedSlots`
- **THEN** nada fica travado

### Requirement: Aluno todo contratado não pode ser escolhido

O aluno com todos os trechos de todos os dias de escola travados:

- SHALL mostrar "Já possui contrato" embaixo do nome, sem caixa de marcar e sem seta;
- SHALL NOT entrar no pedido.

Quando nenhum aluno puder ser escolhido, "Enviar pedido" SHALL ficar desativado e a data de início SHALL continuar editável.

#### Scenario: Um de vários alunos todo contratado (R2b)

- **WHEN** Pedro tem todos os trechos contratados e Bia e Laura não têm nenhum
- **THEN** Pedro mostra "Já possui contrato" sem caixa e sem seta, e Bia e Laura podem ser marcadas

#### Scenario: Único aluno todo contratado (R2c)

- **WHEN** Pedro é o único aluno e tem todos os trechos contratados até 17/12/2027
- **THEN** Pedro mostra "Já possui contrato" e "Enviar pedido" fica desativado
- **AND** ao escolher início em 1º fev 2028, Pedro volta a ter a caixa de marcar

#### Scenario: Aluno marcado fica todo contratado

- **WHEN** Pedro está marcado e o responsável escolhe uma data de início em que todos os trechos dele estão contratados
- **THEN** Pedro é desmarcado e mostra "Já possui contrato"

### Requirement: Alunos indisponíveis vão para o fim da lista

Os alunos do pedido de orçamento SHALL aparecer nesta ordem:

- primeiro os disponíveis;
- depois os indisponíveis (cadastro incompleto ou todo contratado);
- cada grupo em ordem alfabética.

O aluno com cadastro incompleto SHALL mostrar "Cadastro incompleto", sem caixa de marcar e com a seta que abre o fluxo de completar.

#### Scenario: Família com todos os casos

- **WHEN** a família tem Bia e Laura disponíveis, Davi com cadastro incompleto e Pedro todo contratado
- **THEN** a lista mostra Bia, Laura, Davi, Pedro, e só Bia e Laura têm caixa de marcar

#### Scenario: Cadastro completado

- **WHEN** o responsável completa o cadastro do Davi e volta
- **THEN** Davi aparece com a caixa desmarcada, no lugar alfabético dele entre os disponíveis

### Requirement: Horário ocupado com a tela aberta

Quando o envio responder 422 `service_request.item.slot_taken`, o app SHALL mostrar a mensagem da API e recarregar os alunos, para as travas novas aparecerem.

#### Scenario: Outra assinatura terminou antes do envio

- **WHEN** o outro contrato do Pedro foi assinado depois de a tela abrir e o responsável envia o pedido
- **THEN** o app mostra "Um ou mais horários pedidos já têm contrato com outro motorista." e os trechos contratados do Pedro aparecem travados
