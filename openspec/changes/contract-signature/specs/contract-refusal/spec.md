## Purpose

Deixa cada parte recusar o contrato pelo app antes de assinar, com um motivo da lista do seu papel. A tela é honesta quando o serviço de assinatura está fora ou quando a pessoa já assinou (design D3, D11 e D16). Canvas: Responsável · Assinatura 5 e 12; Motorista · Assinatura 3.

## ADDED Requirements

### Requirement: Quando "Recusar contrato" aparece

"Recusar contrato" SHALL aparecer no detalhe só quando:

- `canViewerRefuse` é verdadeiro;
- o documento é `ready`;
- a tela não está em indisponível, confirmando, confirmação pendente nem prazo vencido.

#### Scenario: Responsável já assinou

- **WHEN** o responsável lê um contrato `awaitingDriver`
- **THEN** o detalhe não tem "Recusar contrato"

#### Scenario: Motorista antes do responsável

- **WHEN** o motorista lê um contrato `awaitingClient`
- **THEN** o detalhe tem "Recusar contrato"

### Requirement: Folha de recusa

"Recusar contrato" SHALL abrir uma folha com:

- o título "Recusar contrato" e o subtítulo "O contrato é cancelado, e {nome completo da outra parte} recebe o aviso com o motivo." (ou "O contrato é cancelado e {nome completo da outra parte} recebe o aviso. O relato fica restrito à equipe Vanep." quando o motivo escolhido é "Outro");
- os motivos do papel, um por linha, com rádio, na ordem de `reasonsFor`, com os rótulos do design D16;
- "Recusar contrato" (destrutivo) e "Voltar".

A folha SHALL NOT pedir uma segunda confirmação.

#### Scenario: Motivos do responsável

- **WHEN** o responsável abre a folha
- **THEN** ela lista "Encontrei outro transporte", "Não preciso mais do transporte", "Discordo de algum termo do contrato", "Há dados errados no contrato" e "Outro"

### Requirement: Outro motivo

Com "Outro", a folha SHALL mostrar o campo "Conte o motivo", obrigatório, com contador e no máximo 280 caracteres. O botão destrutivo SHALL habilitar só com um motivo escolhido e, em "Outro", com texto que não seja só espaço.

#### Scenario: Outro sem texto

- **WHEN** a pessoa escolhe "Outro" e não escreve nada
- **THEN** "Recusar contrato" fica desabilitado

#### Scenario: Limite do texto

- **WHEN** a pessoa tenta escrever o 281º caractere em "Conte o motivo"
- **THEN** o campo não aceita, e o contador mostra 280/280

### Requirement: Enviar a recusa

Ao tocar em "Recusar contrato", a folha SHALL mostrar um spinner no botão e não fechar por arrasto enquanto envia. Com 200, a folha SHALL fechar, e o detalhe SHALL mostrar o contrato devolvido pelo back, sem outra requisição. O texto de "Outro" SHALL NOT aparecer em nenhuma tela depois de enviado.

#### Scenario: Recusa aceita

- **WHEN** o responsável recusa com "Encontrei outro transporte" e o back responde 200 com o contrato `CANCELLED`
- **THEN** a folha fecha e a tela mostra "Contrato cancelado" com o card do motivo: "Você recusou o contrato" e "Encontrei outro transporte"

### Requirement: Serviço fora ou sem conexão

Com `providerUnavailable`, `network` ou `unexpected`, a folha SHALL continuar aberta, com o motivo e o texto mantidos, e mostrar o erro dentro dela, com "Tentar de novo". Apenas `providerUnavailable` (503) afirma "Nada mudou no contrato"; `network` e `unexpected` orientam atualizar o contrato para conferir o estado. Com `reasonNotAllowed`, a folha SHALL continuar aberta pedindo para escolher outro motivo, sem oferecer "Tentar de novo" até a escolha mudar.

#### Scenario: Serviço fora

- **WHEN** o back responde 503 com `code` `contract.signature.provider_unavailable`
- **THEN** a folha mostra "Não conseguimos registrar a recusa agora. Nada mudou no contrato. Tente de novo em instantes." e "Tentar de novo", com o motivo ainda escolhido

### Requirement: Recusa que o back não aceita mais

Em cada caso, a folha SHALL fechar e o contrato SHALL ser recarregado:

- `alreadySigned` avisa "Você já assinou este contrato, então ele não pode mais ser recusado.";
- `notAwaiting` avisa "Este contrato não aguarda mais assinatura. Atualizamos a tela.";
- `disabled` avisa "A recusa pelo app não está disponível para este contrato.";
- `notFound` e `forbidden` fecham a folha e recarregam o detalhe (que vai para indisponível).

#### Scenario: Assinou pelo e-mail antes de recusar

- **WHEN** o responsável assinou pelo e-mail do serviço, depois tenta recusar, e o back responde 409 `contract.refusal.already_signed`
- **THEN** a folha fecha, o detalhe mostra "Aguardando o motorista" e aparece o aviso

### Requirement: Erro no texto da recusa

`noteRequired` e `noteTooLong` SHALL aparecer como erro no campo "Conte o motivo", com a folha aberta.

#### Scenario: Texto recusado pelo back

- **WHEN** o back responde 422 com `code` `contract.refusal.note_required`
- **THEN** o campo "Conte o motivo" mostra o erro e a folha continua aberta
