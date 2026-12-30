## Purpose

Exibe uma tela exclusiva e focada no problema quando o contrato `AWAITING_SIGNATURES` não pode seguir para assinatura: falha de envio por e-mail inválido de quem lê ou da outra parte, falha técnica de envio, falha na geração do contrato ou assinatura ainda não liberada para o motorista (design D12b). Segue o mesmo padrão visual da tela de cancelado (`VanepOutcomeHeader`, `VanepNoticeBanner`, `VanepTimeline`, `VanepMenuCard`, `VanepBottomBar`), sem repetir o resumo do contrato nem citar provedor externo.

## ADDED Requirements

### Requirement: Estados cobertos pela tela exclusiva

Com o contrato em `AWAITING_SIGNATURES` e fora de cancelado, o mapeador `contractBlockedViewOf` SHALL devolver um `ContractBlockedView` nos cinco casos abaixo, nesta prioridade:

1. documento `failed` ou `unknown` → `documentFailed`;
2. `signature.status == sendFailed` com `signatureSendFailureScopeOf` igual a `viewerEmail` → `yourEmailInvalid`;
3. `signature.status == sendFailed` com `signatureSendFailureScopeOf` igual a `otherParty` → `otherPartyPending`;
4. `signature.status == sendFailed` com `signatureSendFailureScopeOf` igual a `technical` → `sendFailedTechnical`;
5. assinatura ainda pendente (`notSent`, `awaitingClient` ou `awaitingDriver`) com `signingPhase == signingUnavailable` → `signingUnavailable`.

Nos demais estados, `contractBlockedViewOf` SHALL devolver `null`.

#### Scenario: E-mail inválido do responsável lido pelo motorista

- **WHEN** o motorista abre um contrato com `signature.status == sendFailed` e `sendFailureCode == invalidClientEmail`
- **THEN** o mapeador devolve `otherPartyPending`, sem expor qual dado da outra parte falhou

#### Scenario: Ambos os e-mails inválidos

- **WHEN** qualquer uma das partes abre um contrato com `signature.status == sendFailed` e `sendFailureCode == invalidSignerEmail`
- **THEN** o mapeador devolve `yourEmailInvalid`

### Requirement: Tela limpa e focada no problema

A tela exclusiva SHALL mostrar:

- cabeçalho sobre `surface` com botão fechar (`CloseButton`) e botão atualizar (`refresh`);
- `VanepOutcomeHeader` com tom `warning`, título e subtítulo do caso;
- `VanepNoticeBanner` com o tom, o título e a mensagem do caso;
- seção com `VanepTimeline` de ícones (horário só nos passos concluídos; sem subtítulos nos demais passos);
- `VanepMenuCard` com uma linha limpa "Ver contrato", sem subtítulo;
- botão destrutivo "Recusar contrato" apenas quando `canViewerRefuse` é verdadeiro e o caso é de `sendFailed`;
- `VanepBottomBar` com o botão primário e o botão secundário do caso.

A tela SHALL NOT exibir card de resumo do contrato, card de prazo nem citar provedor ou serviço externo de assinatura.

#### Scenario: Seu e-mail inválido exibe mensagem genérica e atalho para Dados pessoais

- **WHEN** a pessoa vê `yourEmailInvalid`
- **THEN** o banner âmbar usa mensagem genérica honesta sem citar o e-mail atual da sessão (pois a pessoa pode já ter alterado o e-mail em Dados pessoais), o rodapé tem "Ver dados pessoais" (primário) e "Suporte Vanep" (secundário), e o menu tem "Ver contrato"

#### Scenario: Pendência na outra parte é igual para os dois lados

- **WHEN** responsável ou motorista vê `otherPartyPending`
- **THEN** ambos veem "Envio para assinatura pausado", banner azul "Aguarde a liberação da assinatura", "Ver contrato", "Recusar contrato", e rodapé "Atualizar status" + "Suporte Vanep"

#### Scenario: Assinatura ainda não liberada

- **WHEN** qualquer parte vê `signingUnavailable`
- **THEN** a tela mostra "Assinatura ainda não liberada" com o banner azul "Você não precisa fazer nada agora" e "Avisaremos quando o contrato estiver pronto para assinar.", sem "Ver dados pessoais" e sem "Recusar contrato"

### Requirement: Ações da tela exclusiva

- "Ver contrato" SHALL abrir a visualização completa somente leitura do contrato (`ContractReadOnlyPage`, reaproveitando `ContractDetailBody` sem cards de status e sem nota de aditivo), permitindo voltar à tela de bloqueio;
- "Ver dados pessoais" SHALL abrir `PersonalDataPage`, disponível apenas em `yourEmailInvalid`;
- "Suporte Vanep" SHALL abrir o destino de atendimento da Vanep (`VanepComingSoonPage`);
- "Atualizar status" SHALL chamar `ContractDetailCubit.refresh()` (indicando carregamento no botão e reconsultando a disponibilidade da assinatura quando em `signingUnavailable`);
- "Recusar contrato" SHALL abrir a mesma folha de recusa do detalhe.

#### Scenario: Abrir detalhes do contrato a partir da tela bloqueada

- **WHEN** a pessoa toca em "Ver contrato" na tela bloqueada
- **THEN** abre o detalhe completo do contrato em modo consulta com botão voltar para a tela bloqueada
