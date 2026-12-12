## Purpose

Define o que cada linha de contrato mostra nas listas do motorista e do responsável: título, subtítulo, avatar, rótulo à direita e prazo, conforme o papel de quem vê e o grupo do contrato. Uma regra só serve a todas as listas desta change.

## ADDED Requirements

### Requirement: Título e subtítulo por papel

A linha SHALL montar título e subtítulo conforme o papel de quem vê:

- **Motorista:** o título é `clientName`. O subtítulo é o primeiro nome de cada um dos `dependentNames`, juntados na ordem do back ("Ana", "Ana e Pedro", "Júlia, Enzo e Lívia").
- **Responsável:** o título são os primeiros nomes dos `dependentNames`, juntados do mesmo jeito. O subtítulo é `driverName`.

Quando `dependentNames` vier vazio, a parte dos alunos SHALL ser omitida, sem texto de reserva. No motorista, só o nome do responsável aparece.

#### Scenario: Motorista com dois alunos

- **WHEN** o motorista vê um contrato ativo de Ana e Pedro com a responsável "Carla Mendes"
- **THEN** a linha mostra "Carla Mendes" como título e "Ana e Pedro" embaixo

#### Scenario: Responsável

- **WHEN** o responsável vê um contrato ativo do Pedro com o motorista "João Pedro"
- **THEN** a linha mostra "Pedro" como título e "João Pedro" embaixo

### Requirement: Avatar

A linha SHALL mostrar um avatar com a inicial do título, no padrão de avatar com inicial do app. Em contrato encerrado, o avatar SHALL usar o tom neutro (cinza).

#### Scenario: Encerrado

- **WHEN** a linha é de um contrato `CANCELLED`
- **THEN** o avatar tem a inicial do título e o tom neutro

### Requirement: Rótulo e prazo do pendente

Num contrato `AWAITING_SIGNATURES`, a vez de quem vê SHALL vir só de `signature.status`: `AWAITING_CLIENT` é a vez do responsável, e `AWAITING_DRIVER` é a vez do motorista.

- **Na vez de quem vê:** o rótulo SHALL ser "Assinar", no tom de atenção. O subtítulo SHALL ganhar " · faltam {n} h" a partir de `signature.deadlineAt`, com a mesma regra de horas do detalhe do contrato (menos de 1 h tem texto próprio). Com o prazo vencido ou sem `deadlineAt`, o trecho do prazo SHALL ser omitido.
- **Fora da vez de quem vê:** o rótulo SHALL ser "Aguardando", no tom neutro, sem prazo. Isso vale para todo o resto: `NOT_SENT`, `SEND_FAILED`, `FINISHING`, vez da outra parte e `signature` nulo.

#### Scenario: Vez do motorista

- **WHEN** o motorista vê um pendente com `signature.status = AWAITING_DRIVER` e `deadlineAt` daqui a 20 h e 10 min, da responsável "Maria Oliveira" e da aluna Ana
- **THEN** a linha mostra "Maria Oliveira", "Ana · faltam 20 h" e o rótulo "Assinar"

#### Scenario: Vez da outra parte

- **WHEN** o motorista vê um pendente com `signature.status = AWAITING_CLIENT`
- **THEN** a linha mostra o rótulo "Aguardando" e nenhum prazo

#### Scenario: Envio falhou ou finalizando

- **WHEN** o responsável vê um pendente com `signature.status` igual a `SEND_FAILED`, `NOT_SENT` ou `FINISHING`
- **THEN** a linha mostra o rótulo "Aguardando" e nenhum prazo

### Requirement: Rótulo do ativo

Num contrato do grupo ativo:

- `SUSPENDED` SHALL mostrar "Suspenso", no tom neutro, nos dois papéis.
- `SIGNED` e `ACTIVE` SHALL mostrar "Ativo", no tom de sucesso, para o responsável. Para o motorista, não há rótulo.

#### Scenario: Ativo do responsável

- **WHEN** o responsável vê um contrato `SIGNED` que ainda não começou
- **THEN** a linha mostra o rótulo "Ativo"

#### Scenario: Ativo do motorista

- **WHEN** o motorista vê um contrato `ACTIVE`
- **THEN** a linha não tem rótulo

#### Scenario: Suspenso

- **WHEN** qualquer papel vê um contrato `SUSPENDED`
- **THEN** a linha mostra o rótulo "Suspenso"

### Requirement: Encerrado sem ano nem rótulo

A linha de um contrato do grupo encerrado SHALL mostrar só título e subtítulo, sem rótulo, sem ano e sem data.

#### Scenario: Encerrado do responsável

- **WHEN** o responsável vê um contrato `ENDED` da Ana com o motorista "Carlos Souza"
- **THEN** a linha mostra "Ana" e "Carlos Souza", sem ano e sem rótulo

### Requirement: Tocar na linha abre o contrato

Tocar numa linha SHALL abrir o detalhe do contrato pelo `token`, com o papel de quem vê. Ao voltar do detalhe, a lista de onde a linha veio SHALL ser recarregada, porque o contrato pode ter mudado (assinado, recusado ou cancelado).

#### Scenario: Assinar a partir da lista

- **WHEN** o motorista toca num pendente com "Assinar", assina e volta
- **THEN** a lista é recarregada e o contrato sai de "Pendentes"
