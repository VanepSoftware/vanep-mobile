## Purpose

Mostra o contrato que caiu antes de ser assinado, para as duas partes e por qualquer motivo, num layout só. A tela diz o que aconteceu e o que a pessoa pode fazer agora, sem data nem hora do cancelamento, que o back não manda (design D12 e D13). Os textos de cada caso estão na tabela do design D12. Canvas: Responsável · Assinatura 7, 8 e 14 a 17 e 19; Motorista · Assinatura 5, 7, 8, 9, 11 e 12.

## ADDED Requirements

### Requirement: Um layout para todo contrato cancelado

Um contrato `CANCELLED` com `signature` SHALL abrir no layout de cancelado, nos dois lados, decidido só pelo mapeador (`ContractCancelledView`). Um `CANCELLED` sem `signature` (contrato do admin) SHALL manter o detalhe da VAN-31.

#### Scenario: Contrato do admin cancelado

- **WHEN** o detalhe abre um contrato `CANCELLED` com `signature: null`
- **THEN** ele mostra o detalhe da VAN-31 com a linha "Cancelado"

### Requirement: Partes da tela de cancelado

A tela de cancelado SHALL ter, de cima para baixo:

1. o cabeçalho, só com o X;
2. o cabeçalho de resultado (`VanepOutcomeHeader` vermelho, `block` e "Contrato cancelado"), sem subtítulo;
3. o card do motivo;
4. "Assinaturas", como linha do tempo;
5. "Resumo do contrato", com a outra parte, sem selo, e as linhas Valor, Aluno e Período;
6. o card azul do caso;
7. no máximo dois botões.

Só o caso "cancelado depois de assinado" tem, entre o resumo e o card azul, a linha "Contrato assinado (PDF)".

#### Scenario: Motorista vê o responsável no resumo

- **WHEN** o motorista abre um contrato cancelado
- **THEN** o resumo mostra "Maria Oliveira" e "Responsável", sem o selo "Cancelado"

#### Scenario: Responsável vê o nome completo do motorista no resumo

- **WHEN** o responsável abre um contrato cancelado com o motorista "João Pedro Lima"
- **THEN** o resumo mostra "João Pedro Lima" e a van, sem o selo "Cancelado"

### Requirement: Card do motivo

O card do motivo SHALL dizer quem cancelou e por quê, como informação principal da tela, com o sinal, o título e a caixinha da tabela do design D12:

- a outra parte recusou: o avatar da outra parte e "{primeiro nome} recusou o contrato" (para o responsável, com "Seu motorista" embaixo), e a caixinha com o motivo como quem recusou escolheu;
- você recusou: o seu avatar, "Você recusou o contrato" e a caixinha com o seu motivo;
- prazo: `timer_off` e "Você não assinou no prazo" ou "{primeiro nome} não assinou no prazo", sem caixinha;
- vaga já preenchida: `event_seat`, "A vaga de {alunos} já foi preenchida" e a caixinha "{alunos} já tem outro contrato assinado para os mesmos dias e trechos.";
- equipe Vanep: a marca da Vanep e "A equipe Vanep cancelou o contrato", sem caixinha;
- motivo desconhecido: `block` e "Este contrato foi cancelado", sem caixinha.

Na recusa com `OTHER`, o card SHALL NOT ter caixinha: o texto do "Outro" só a Vanep lê, e o back não manda o `refusalNote` às partes. O card SHALL terminar com "Este contrato não vale para nenhuma das partes.", ou "Este contrato não vale mais para nenhuma das partes." no caso "cancelado depois de assinado".

#### Scenario: O motorista recusou, visto pelo responsável

- **WHEN** o responsável abre um contrato com `driverRefused` e `noSeats`
- **THEN** o card do motivo mostra o avatar de "João Pedro Lima", "João recusou o contrato", "Seu motorista", "Não tenho mais vaga" e "Este contrato não vale para nenhuma das partes."

#### Scenario: A própria recusa

- **WHEN** o responsável abre um contrato com `clientRefused` e `foundAnotherTransport`
- **THEN** o card do motivo mostra o avatar de "Maria Oliveira", "Você recusou o contrato" e "Encontrei outro transporte"

#### Scenario: Recusa por outro motivo

- **WHEN** o motorista abre um contrato com `clientRefused` e `other`
- **THEN** o card do motivo mostra "Maria recusou o contrato", sem caixinha

### Requirement: Sem data do cancelamento

Nenhuma parte da tela de cancelado SHALL mostrar a data ou a hora do cancelamento nem do prazo vencido. Os horários das assinaturas feitas e do aceite continuam.

#### Scenario: Cancelado pela equipe

- **WHEN** o motorista abre um contrato cancelado pela equipe Vanep
- **THEN** a linha "Cancelado pela equipe Vanep" não tem data nem hora

### Requirement: Linha do tempo do cancelado

"Assinaturas" SHALL ter, em ordem, "Aceite da proposta" (com o `createdAt`), a linha do responsável, a do motorista e, só em `slotTaken` e `adminCancelled`, uma linha final vermelha em negrito ("Cancelado: vaga já preenchida" ou "Cancelado pela equipe Vanep"). Cada linha de parte SHALL ser uma destas, com os rótulos do design D12 e D16:

- assinou: verde, "Sua assinatura" ou "Assinatura do motorista|responsável", com o horário;
- recusou: vermelha, "Você recusou" ou "{primeiro nome} recusou", sem o motivo, que fica no card do motivo;
- não assinou no prazo: vermelha, "Você não assinou no prazo" ou "{primeiro nome} não assinou no prazo";
- não chegou a vez: cinza, "Sua assinatura" ou "Assinatura do motorista|responsável", sem horário.

#### Scenario: O motorista recusou depois de o responsável assinar

- **WHEN** o responsável abre um contrato com `driverRefused`, `noSeats` e `clientSignedAt`
- **THEN** "Assinaturas" mostra "Aceite da proposta", "Sua assinatura" com o horário e "João recusou"

### Requirement: Texto por caso

O card do motivo e o card azul SHALL seguir as tabelas do design D12, pelos sete casos: a outra parte recusou, você recusou, o seu prazo terminou, o prazo da outra parte terminou, vaga já preenchida, equipe Vanep e equipe Vanep depois de assinado. Quem recusou sai do `cancelReason` e de quem lê; quem perdeu o prazo, do `missedDeadlineParty`. Os nomes SHALL vir sem artigo.

#### Scenario: Prazo do motorista, visto pelo responsável

- **WHEN** o responsável abre um contrato com `signatureExpired` e `clientSignedAt`
- **THEN** o card do motivo mostra "João não assinou no prazo", sem caixinha

### Requirement: Cancelado depois de assinado

Num contrato em que `wasCancelledAfterSigning` é verdadeiro, a tela de cancelado SHALL usar o mesmo layout, com:

- o card do motivo "A equipe Vanep cancelou o contrato", terminando com "Este contrato não vale mais para nenhuma das partes.";
- as duas assinaturas com horário e a linha final "Cancelado pela equipe Vanep";
- a linha "Contrato assinado (PDF)" depois do resumo, quando há `signedPdfSha256`, abrindo o PDF assinado;
- o card azul e os botões do caso da equipe Vanep.

Nos outros casos, a tela de cancelado SHALL NOT ter linha do PDF.

#### Scenario: A equipe cancelou um contrato assinado

- **WHEN** o responsável abre um contrato `CANCELLED` com `adminCancelled`, as duas assinaturas e `signedPdfSha256`
- **THEN** o card do motivo mostra "A equipe Vanep cancelou o contrato" e "Este contrato não vale mais para nenhuma das partes.", "Assinaturas" mostra as duas assinaturas com horário e "Cancelado pela equipe Vanep", e a linha "Contrato assinado (PDF)" abre o PDF assinado

### Requirement: Ações por caso

Os botões SHALL seguir a tabela do design D12:

- o motorista sempre tem "Ver negociações" e "Falar com a equipe Vanep";
- o responsável tem dois botões por caso, entre "Buscar outro motorista", "Pedir novo orçamento", "Buscar outros motoristas", "Ver minhas vans" e "Falar com a equipe Vanep".

#### Scenario: Prazo do responsável

- **WHEN** o responsável abre um contrato cancelado pelo próprio prazo
- **THEN** os botões são "Pedir novo orçamento" e "Buscar outros motoristas"

### Requirement: Destino das ações

As ações SHALL ser montadas no `app.dart` e chegar ao `contracts` por callback:

- buscar abre a busca de motoristas;
- "Pedir novo orçamento" abre o pedido de orçamento ao `driverToken` do contrato;
- "Ver minhas vans" abre a aba Vans do responsável;
- "Ver negociações" abre a aba Propostas do motorista;
- "Falar com a equipe Vanep" abre a página "Em breve".

#### Scenario: Novo orçamento ao mesmo motorista

- **WHEN** o responsável toca em "Pedir novo orçamento" num contrato cancelado
- **THEN** abre o pedido de orçamento ao motorista daquele contrato

#### Scenario: Equipe Vanep

- **WHEN** a pessoa toca em "Falar com a equipe Vanep"
- **THEN** abre a página "Em breve"
