## Purpose

Mostra no detalhe do contrato, para o responsável e para o motorista, onde a assinatura está: de quem é a vez, até quando, quem já assinou, o "Finalizando", o PDF assinado e a consulta automática enquanto algo está andando (design D7 a D10 e D13). O contrato assinado tem tela própria (`contract-signed`, design D12c). Os textos de cada estado estão nas tabelas do design D9. Canvas: Responsável · Assinatura 3, 4, 6 e 9 e Contrato · 3; Motorista · Assinatura 1, 2, 4 e 6; Propostas · 8.

## ADDED Requirements

### Requirement: Estado da assinatura decidido pelo mapeador

Com `signature` e o documento `ready`, o mapeador SHALL derivar um `ContractSignatureView` do contrato, de quem lê e do estado do cubit. As opções no detalhe normal são `preparing`, `preparingSlow`, `yourTurn`, `waitingOther`, `confirming`, `confirmMissing`, `finishing`, `finishingSlow`, `signed` e `deadlinePassed`. Os estados `cancelled`, `sendFailed`, `signingUnavailable` e documento `failed` têm telas exclusivas (`contract-cancelled` e `contract-blocked`), retornando `none` no mapeador de assinatura. `signed` continua no mapeador (para qualquer contrato `SIGNED` com `signature` e documento `ready`), e é com ele que a página abre a tela própria do contrato assinado (`contract-signed`). A página SHALL ler só esses valores. Sem `signature`, o detalhe SHALL ficar como na VAN-31.

#### Scenario: Contrato do admin

- **WHEN** o detalhe abre um contrato com `signature: null`
- **THEN** ele mostra o mesmo que mostrava na VAN-31

### Requirement: Card do topo

Cada `ContractSignatureView` SHALL ter o card do topo da tabela do design D9, para o lado de quem lê. Os estados com prazo levam o chip das horas que faltam. `signed` não tem card: enquanto o contrato está `SIGNED`, a tela própria (`contract-signed`) entra no lugar do detalhe. `ACTIVE` e os status seguintes mantêm a linha de situação da VAN-31.

#### Scenario: Responsável espera o motorista

- **WHEN** o responsável lê um contrato `awaitingDriver` com `deadlineAt` 05/12 15:10
- **THEN** o topo diz "Aguardando o motorista" e "João tem até 05/12 às 15:10 para assinar."

#### Scenario: Motorista na vez

- **WHEN** o motorista lê um contrato `awaitingDriver`
- **THEN** o topo diz "Sua vez de assinar" e "Assine até {dia} às {hora} para confirmar a vaga de Pedro."

### Requirement: Nomes das partes

Dentro de uma frase (card do topo, notas, textos do cancelado), a outra parte SHALL aparecer pelo primeiro nome, com o `firstNameOf` que já existe. Onde a pessoa é identificada (as linhas de "Assinaturas", o "Resumo do contrato" e o subtítulo da folha de recusa), SHALL aparecer o nome completo que o back manda.

#### Scenario: Nome composto

- **WHEN** o responsável lê um contrato `awaitingDriver` com o motorista "João Pedro Lima"
- **THEN** o card do topo diz "João tem até…" e a linha de "Assinaturas" diz "João Pedro Lima"

### Requirement: Nomes dos alunos

`{alunos}` SHALL ser o primeiro nome de cada aluno do contrato ("Pedro", "Ana e Pedro"), e o verbo SHALL ir para o plural quando houver mais de um.

#### Scenario: Dois alunos

- **WHEN** o motorista lê um contrato `finishing` de Ana e Pedro
- **THEN** a nota diz "Ana e Pedro entram na sua rota quando o contrato for finalizado. Avisamos por aqui e por e-mail."

### Requirement: Prazo da vez

O prazo SHALL ser mostrado na hora local do aparelho, como "{dd/MM} às {HH:mm}". As horas que faltam SHALL ser inteiras, arredondadas para baixo ("47 h"), ou "< 1 h" abaixo de uma hora, num `VanepExpiryChip` âmbar abaixo de 12 h.

#### Scenario: Pouco tempo

- **WHEN** faltam 40 minutos para o `deadlineAt`
- **THEN** o chip mostra "< 1 h" em âmbar

### Requirement: Prazo vencido antes do cancelamento

Com o `deadlineAt` no passado e o contrato ainda `AWAITING_SIGNATURES`, o detalhe SHALL mostrar `deadlinePassed` ("O prazo para assinar terminou."), esconder "Revisar e assinar" e "Recusar contrato" e consultar o contrato sozinho pela sequência do prazo vencido (30, 30 e 60 s, design D7). Quando a sequência acaba sem mudança, a tela SHALL continuar no `deadlinePassed`.

#### Scenario: Prazo vencido antes da varredura

- **WHEN** o responsável abre um contrato `awaitingClient` cujo `deadlineAt` passou há 30 s
- **THEN** o topo diz "O prazo para assinar terminou." e o rodapé não tem "Revisar e assinar" nem "Recusar contrato"

#### Scenario: O back cancela durante a espera

- **WHEN** o detalhe está em `deadlinePassed` e a leitura de 1 min devolve o contrato `CANCELLED` com `signatureExpired`
- **THEN** a tela vira "Contrato cancelado" e para de consultar

### Requirement: Seção "Assinaturas"

Com `signature`, "Partes" SHALL dar lugar a "Assinaturas": uma linha por parte (responsável e depois motorista), com avatar de iniciais e o estado da assinatura. Os estados são assinou (com o horário), na vez (com o prazo), esperando ou confirmando. Sem `signature`, "Partes" SHALL ficar como na VAN-31.

#### Scenario: Motorista na vez

- **WHEN** o motorista lê um contrato `awaitingDriver`
- **THEN** "Assinaturas" mostra "Maria Oliveira assinou" com o horário e "Você" com "Assine até {dia} às {hora}"

### Requirement: Rodapé e notas por estado

O rodapé e a nota de cada `ContractSignatureView` SHALL seguir as tabelas do design D9:

- quem está na vez tem "Revisar e assinar" e "Recusar contrato";
- o motorista esperando o responsável tem só "Recusar contrato";
- o responsável esperando o motorista não tem botão;
- `finishing` tem "Falar com o motorista" no lado do responsável;
- `signed` não tem rodapé aqui: as ações dele estão na tela própria (`contract-signed`).

#### Scenario: Motorista antes da vez

- **WHEN** o motorista lê um contrato `awaitingClient`
- **THEN** o rodapé tem só "Recusar contrato", com a nota "Não tem mais vaga? Recuse agora: Maria recebe o aviso e não assina à toa."

### Requirement: Falar com o motorista

"Falar com o motorista" SHALL abrir a conversa com o motorista do contrato, achada na lista de conversas pelo `driverToken`. Sem conversa, o app SHALL avisar "Não encontramos a conversa com o motorista."

#### Scenario: Conversa com o motorista

- **WHEN** o responsável toca em "Falar com o motorista" num contrato assinado
- **THEN** a conversa com aquele motorista abre

### Requirement: Ver alunos da van

"Ver alunos da van" SHALL abrir os alunos da van do `vehicleToken` do contrato. Se essa van não está na lista do motorista, SHALL abrir as vans do motorista.

#### Scenario: Van encontrada

- **WHEN** o motorista toca em "Ver alunos da van" num contrato assinado
- **THEN** abrem os alunos da van do contrato

### Requirement: PDF assinado no detalhe

Com `signedPdfSha256`, a linha do PDF SHALL dizer "Contrato assinado (PDF)", com "Com as duas assinaturas e o registro de autenticidade", e abrir o visualizador da VAN-31 com o PDF assinado. Num `SIGNED` sem `signedPdfSha256`, a linha SHALL abrir o original, como hoje. Se o visualizador fecha com `signedDocumentNotReady`, o detalhe SHALL recarregar o contrato.

#### Scenario: Abrir o assinado

- **WHEN** o responsável toca em "Contrato assinado (PDF)"
- **THEN** o visualizador abre o PDF de `/document/signed?v={signedPdfSha256}`, com "Compartilhar" e "Baixar"

### Requirement: PDF no finalizando

Em `finishing`, a linha do PDF SHALL abrir o original e dizer "Ainda sem as assinaturas."

#### Scenario: Finalizando

- **WHEN** o detalhe está em `finishing`
- **THEN** a linha "Contrato em PDF" abre o PDF original, com a nota

### Requirement: Consulta automática por motivo

O `ContractDetailCubit` SHALL consultar o contrato sozinho por um motivo de cada vez, nesta prioridade: documento `PENDING`, confirmando, preparando, `finishing` e prazo vencido. Cada motivo tem a sua sequência de esperas e o seu fim, como no design D7. As esperas SHALL ser injetáveis por motivo.

#### Scenario: Finalizando vira assinado

- **WHEN** o detalhe está em `finishing` e a leitura de 1 min 30 s devolve `SIGNED`
- **THEN** a tela própria "Contrato assinado!" entra no lugar do detalhe e a consulta para

### Requirement: Regras da consulta

A consulta SHALL recarregar só o contrato, sem voltar a "carregando", e contar a falha de rede como tentativa. Ela SHALL parar em segundo plano e, ao voltar, recarregar uma vez e continuar; tanto `confirming` quanto `confirmMissing` recomeçam `confirming` da primeira espera. Ela SHALL recomeçar do zero quando o motivo muda e parar no `close`. Puxar para atualizar e "Atualizar" SHALL recarregar a qualquer momento, sem reiniciar a sequência.

#### Scenario: Volta do navegador no Android

- **WHEN** o app volta ao primeiro plano em "Confirmando", depois de 4 consultas
- **THEN** o cubit recarrega uma vez e a sequência do confirmando recomeça da primeira espera

### Requirement: Prazo em "Proposta aceita"

Na "Proposta aceita", com o documento `ready` e `signature.status == awaitingClient`, a etapa "Sua assinatura" SHALL mostrar "Faltam {h} h" (ou "< 1 h"), calculado com o mesmo formatador do detalhe. Sem prazo, ela SHALL ficar só com o rótulo. O `client_proposals` SHALL receber o texto pronto pelo `app.dart`, sem importar o `contracts`.

#### Scenario: Contrato enviado para assinatura

- **WHEN** "Proposta aceita" lê um contrato `awaitingClient` com 47 h e meia até o prazo
- **THEN** a etapa "Sua assinatura" mostra "Faltam 47 h"

### Requirement: O contrato toma o lugar da "Proposta aceita"

"Ver contrato", na "Proposta aceita", SHALL trocar a página pelo detalhe do contrato, e voltar do contrato SHALL levar para onde a família começou o aceite (Início, Propostas ou o chat), nunca de novo para a "Proposta aceita" (design D13).

#### Scenario: Voltar do contrato depois do aceite

- **WHEN** o responsável aceita uma proposta, toca em "Ver contrato" e depois volta
- **THEN** a tela que aparece é a de onde ele abriu a proposta, sem passar pela "Proposta aceita"

### Requirement: Pushes da assinatura não navegam

`pushNavigationTargetFrom` SHALL devolver `null` para `CONTRACT_AWAITING_DRIVER_SIGNATURE`, `CONTRACT_SIGNED` e `CONTRACT_CANCELLED`. Esses pushes aparecem como qualquer outro; a navegação pelo toque é da VAN-100.

#### Scenario: Toque no push de contrato assinado

- **WHEN** a pessoa toca num push `CONTRACT_SIGNED`
- **THEN** o app abre sem navegar para nenhuma tela
