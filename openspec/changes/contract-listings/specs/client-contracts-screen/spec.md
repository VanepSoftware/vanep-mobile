## Purpose

Define a tela "Contratos" do responsável, aberta pelo atalho "Contratos" da Início: os contratos em andamento (pendentes e ativos) numa lista só, e a entrada para os encerrados.

## ADDED Requirements

### Requirement: O atalho abre a tela de contratos

Tocar no atalho "Contratos" da Início do responsável SHALL abrir a tela "Contratos", não mais "Em breve". A regra de quando o atalho fica aceso não muda: só com van vinculada.

#### Scenario: Atalho aceso

- **WHEN** o responsável com van vinculada toca em "Contratos"
- **THEN** a tela "Contratos" abre

### Requirement: Em andamento junta pendentes e ativos

A tela SHALL ter o cabeçalho "Contratos" com voltar, a seção "Em andamento" e o card "Encerrados".

- **Linhas:** "Em andamento" SHALL listar primeiro todos os pendentes e depois os ativos, cada grupo na ordem do back, com a linha de contrato do responsável.
- **Total:** o total à direita do título SHALL ser `pending + active`, vindo de `GET /api/contracts/me/counts`.
- **Páginas:** a lista SHALL pedir as páginas do grupo pendente até `last` e só então as do grupo ativo, com rolagem infinita.
- **Card "Encerrados":** SHALL aparecer só quando `closed > 0` e abrir a tela "Encerrados" (`contract-group-pages`), sem busca.
- **Busca:** a tela não SHALL ter busca.

#### Scenario: Um pendente e um ativo

- **WHEN** o responsável tem o contrato do Pedro aguardando a assinatura dele, com o motorista "João Pedro", e o da Ana ativo, com "Carlos Souza"
- **THEN** "Em andamento 2" mostra "Pedro" ("João Pedro · faltam 41 h", "Assinar") e depois "Ana" ("Carlos Souza", "Ativo")

#### Scenario: Só encerrados

- **WHEN** o responsável tem 0 pendentes, 0 ativos e 3 encerrados
- **THEN** a seção "Em andamento" não aparece e o card "Encerrados" aparece

### Requirement: Vazio, erro e atualização

- **Sem contratos:** com os três totais em zero, a tela SHALL mostrar o estado vazio do app só com o título "Nenhum contrato ainda".
- **Primeira carga:** se falhar, a tela SHALL mostrar a tela de erro com "Tentar de novo".
- **Atualizar:** puxar para atualizar SHALL recarregar os totais e a lista desde o primeiro pendente.
- **Voltar:** ao voltar de um contrato ou de "Encerrados", a tela SHALL recarregar.

#### Scenario: Recusou e voltou

- **WHEN** o responsável abre o pendente pela tela, recusa e volta
- **THEN** a tela recarrega, o contrato sai de "Em andamento" e o card "Encerrados" passa a aparecer
