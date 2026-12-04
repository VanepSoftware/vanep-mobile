## Purpose

Leva cada parte da revisão do contrato à página de assinatura e de volta ao app. Cobre os casos em que a assinatura ainda não está liberada, está desligada, falhou na conexão ou já foi feita (design D3 a D6). Canvas: Responsável · Assinatura 1, 2, 3, 10, 11, 13 e 18; Motorista · Assinatura 2 e 10. Os textos estão no design D16.

## ADDED Requirements

### Requirement: Revisar e assinar, nos dois lados

"Revisar e assinar" SHALL abrir a mesma revisão do contrato para o responsável e para o motorista, sempre que for a vez de quem lê. A regra da VAN-31 SHALL continuar: a caixa "Li e concordo…" só habilita depois da última página, e o botão só habilita marcado.

#### Scenario: Motorista na vez dele

- **WHEN** o motorista abre um contrato `awaitingDriver` e toca em "Revisar e assinar"
- **THEN** a revisão abre com a caixa "Li e concordo…" e o botão "Assinar"

#### Scenario: Botão antes de marcar

- **WHEN** a pessoa chegou à última página e não marcou a caixa
- **THEN** "Assinar" está desabilitado

### Requirement: Botão e linha do serviço de assinatura

O botão da revisão SHALL se chamar "Assinar". Acima dele SHALL vir a linha do serviço de assinatura, num card azul com o ícone `verified_user`. Nenhum texto SHALL citar o nome do serviço de assinatura.

#### Scenario: Linha do serviço

- **WHEN** a revisão abre na vez de quem lê
- **THEN** o card azul diz "Abrimos um serviço seguro de assinatura eletrônica. Lá, confirme seus dados, assine e feche a página para voltar ao app."

### Requirement: Abrir a página de assinatura

Tocar em "Assinar" SHALL pedir o link, mostrando um spinner no botão, e abrir o `url` no navegador do app (`LaunchMode.inAppBrowserView`). A página SHALL NOT abrir em WebView, e o link SHALL NOT ser mostrado nem copiado. O pedido e a abertura SHALL ter um dono só, o `ContractSigningCubit`.

#### Scenario: Link liberado

- **WHEN** o back devolve 200 com o `url`
- **THEN** o app abre o `url` no navegador do app, a revisão fecha e o detalhe entra em "Confirmando sua assinatura"

### Requirement: A revisão devolve o resultado ao detalhe

Quando o pedido do link feito na revisão muda o que o detalhe deve mostrar, a revisão SHALL fechar sozinha e devolver um `ContractReviewExit` ao detalhe, que decide o que fazer:

- navegador aberto → `signingOpened`: o detalhe entra em "Confirmando";
- 409 `not_your_turn`, 409 `not_awaiting`, 403 ou 404 → `contractChanged`: o detalhe recarrega, sem mensagem;
- 409 `already_signed` → `alreadySigned`: o detalhe recarrega e mostra o aviso "Você já assinou…".

Sem conexão, navegador que não abre, erro genérico, preparando e indisponível SHALL manter a revisão aberta.

#### Scenario: O contrato foi cancelado enquanto a pessoa lia

- **WHEN** a pessoa toca em "Assinar" e o back responde 409 `contract.signature.not_awaiting`
- **THEN** a revisão fecha e o detalhe recarrega e mostra o estado novo

#### Scenario: Sem conexão não fecha a revisão

- **WHEN** o pedido do link fica sem resposta
- **THEN** a revisão continua aberta, com a caixa marcada e o aviso de conexão

### Requirement: Navegador que não abre

Quando a abertura do navegador devolve `false`, o app SHALL avisar "Não deu para abrir a assinatura. Tente de novo." e SHALL NOT entrar em "Confirmando".

#### Scenario: Navegador não abre

- **WHEN** a abertura devolve `false`
- **THEN** aparece o aviso e o detalhe continua no estado anterior

### Requirement: Disponibilidade antes do envio

Com o documento `ready` e `signature.status == notSent`, o detalhe SHALL pedir o link uma vez ao carregar o contrato, nos dois lados, só para saber em qual caso o contrato está. O `url` SHALL NOT ser aberto nem guardado:

- o 409 `not_sent` deixa o contrato em "preparando";
- a falha de rede deixa o contrato em "preparando", e a próxima consulta automática SHALL pedir o link de novo;
- o 409 `disabled` deixa o contrato em "indisponível" (`signingUnavailable`);
- qualquer outra resposta (200, `not_your_turn`, `not_awaiting`, `already_signed`, 403, 404) SHALL ser descartada, e o contrato SHALL ser recarregado uma vez.

#### Scenario: Assinatura ainda não enviada

- **WHEN** o contrato carrega com `notSent` e o link responde 409 `contract.signature.not_sent`
- **THEN** o estado é "preparando" e o contrato passa a ser consultado sozinho

#### Scenario: Enviado entre a leitura e o pedido do link

- **WHEN** o contrato carrega com `notSent` e o pedido do link responde 200
- **THEN** o app não abre nada, recarrega o contrato uma vez e mostra o estado novo

#### Scenario: Rede instável com a assinatura desligada

- **WHEN** o primeiro pedido do link falha sem resposta e o da consulta seguinte responde 409 `contract.signature.disabled`
- **THEN** o contrato sai de "preparando" e fica em "indisponível"

### Requirement: Preparando a assinatura

Em "preparando", a revisão SHALL mostrar o card azul com spinner "Preparando a assinatura" e o botão cinza desabilitado "Preparando a assinatura…". Quando o status muda, "Assinar" SHALL liberar na mesma tela.

#### Scenario: Assinatura liberada sozinha

- **WHEN** a revisão está em "Preparando a assinatura…" e a consulta devolve `awaitingClient`
- **THEN** o card some e "Assinar" segue a regra da caixa

### Requirement: Preparando que demora

Quando a consulta do preparando acaba sem mudança, o card SHALL virar "Está demorando mais que o normal", com "Quando a assinatura for liberada, você também recebe o link por e-mail." e "Atualizar".

#### Scenario: Demorando

- **WHEN** as consultas acabam e o status continua `notSent`
- **THEN** a revisão mostra "Está demorando mais que o normal" e "Atualizar"

### Requirement: Assinatura pelo app indisponível

Em "indisponível":

- a revisão SHALL mostrar o card âmbar "Assinatura pelo app indisponível", com o texto do lado de quem lê, e "Assinar" desabilitado;
- o detalhe SHALL NOT mostrar "Recusar contrato" e SHALL NOT consultar o contrato sozinho por esse motivo;
- o motorista SHALL ver o card âmbar no topo do detalhe.

#### Scenario: Ambiente com a assinatura desligada

- **WHEN** o responsável abre um contrato `notSent` e o link responde 409 `contract.signature.disabled`
- **THEN** a revisão mostra "Assinatura pelo app indisponível", "Assinar" fica desabilitado e o detalhe não tem "Recusar contrato"

### Requirement: Confirmando sua assinatura

Depois de abrir a página de assinatura, o `ContractDetailCubit` SHALL guardar o status daquele momento e mostrar "Confirmando sua assinatura" até o status mudar ou até a sequência do confirmando acabar. O estado SHALL viver só em memória.

#### Scenario: Assinatura recebida

- **WHEN** o responsável volta ao app e a consulta devolve `awaitingDriver`
- **THEN** o detalhe sai de "Confirmando" e mostra "Aguardando o motorista"

#### Scenario: App fechado no meio

- **WHEN** o app é encerrado em "Confirmando" e o contrato é aberto de novo
- **THEN** o detalhe abre pelo status do back, sem "Confirmando"

### Requirement: Tela do confirmando

Em "Confirmando", o detalhe SHALL mostrar:

- o card azul com spinner;
- "Confirmando a assinatura" na linha de quem lê, em "Assinaturas";
- só "Abrir a assinatura de novo" no rodapé, com a nota de quem fechou a página antes de assinar;
- nada de "Recusar contrato".

"Abrir a assinatura de novo" SHALL pedir o link de novo e abrir a página.

#### Scenario: Reabrir a assinatura

- **WHEN** a pessoa toca em "Abrir a assinatura de novo"
- **THEN** o app pede o link ao back e abre a página de novo

### Requirement: A confirmação não chegou

Quando a sequência do confirmando acaba sem o status mudar, o detalhe SHALL mostrar:

- o card âmbar "Ainda não recebemos sua assinatura";
- a linha de quem lê de volta a "Assina até {prazo}";
- o rodapé "Abrir a assinatura de novo" (primário) e "Atualizar".

"Recusar contrato" SHALL ficar escondido até a pessoa sair e entrar de novo no contrato.

#### Scenario: Fechou sem assinar

- **WHEN** o responsável fecha a página sem assinar e a sequência do confirmando acaba
- **THEN** o detalhe mostra "Ainda não recebemos sua assinatura", com "Abrir a assinatura de novo" e "Atualizar"

### Requirement: Já assinou ao pedir o link

O 409 `already_signed` SHALL mostrar "Você já assinou este contrato. Estamos finalizando; a tela se atualiza sozinha." e recarregar o contrato. O 409 `not_your_turn` e o 409 `not_awaiting` SHALL só recarregar, sem mensagem. No 403 e no 404, o contrato SHALL ser recarregado, e a leitura que volta 403/404 SHALL mostrar o mesmo que a VAN-31 mostra para um contrato que não abre. Na revisão, os quatro casos fecham a página antes (requisito "A revisão devolve o resultado ao detalhe").

#### Scenario: Assinou pelo e-mail

- **WHEN** o motorista já assinou pelo e-mail do serviço e toca em "Assinar"
- **THEN** aparece o aviso e o detalhe mostra "Assinaturas concluídas"

### Requirement: Sem conexão ao assinar

Quando o pedido do link fica sem resposta, a revisão SHALL continuar aberta, com a caixa marcada, e mostrar embaixo "Sem conexão. Confira a internet e toque em Assinar de novo.", com "Tentar".

#### Scenario: Sem conexão

- **WHEN** o pedido do link fica sem resposta
- **THEN** a revisão mostra o aviso com "Tentar" e não sai da tela
