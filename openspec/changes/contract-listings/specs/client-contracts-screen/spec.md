## Purpose

Define a tela "Contratos" do responsável, aberta pelo atalho "Contratos" da Início: os pendentes e os ativos em seções separadas, como no segmento do motorista, e a entrada para os encerrados.

## ADDED Requirements

### Requirement: O atalho abre a tela de contratos

Tocar no atalho "Contratos" da Início do responsável SHALL abrir a tela "Contratos", não mais "Em breve". A regra de quando o atalho fica aceso não muda: só com van vinculada.

#### Scenario: Atalho aceso

- **WHEN** o responsável com van vinculada toca em "Contratos"
- **THEN** a tela "Contratos" abre

### Requirement: Pendentes e ativos em seções separadas

A tela SHALL ter o cabeçalho "Contratos" com voltar e, nesta ordem:

1. **"Pendentes"**, com o total à direita do título e até 5 linhas do grupo pendente;
2. **"Ativos"**, com o total à direita do título e até 5 linhas do grupo ativo;
3. **o card "Encerrados"**.

- **Linhas:** SHALL usar a linha de contrato do responsável, na ordem do back.
- **Totais:** SHALL vir de `GET /api/contracts/me/counts`. Uma seção com total zero SHALL ficar escondida.
- **Ver todos:** com mais de 5 contratos no grupo, o fim da seção SHALL mostrar "Ver todos os {n} pendentes" ou "Ver todos os {n} ativos", que abre a tela do grupo (`contract-group-pages`) sem busca.
- **Card "Encerrados":** SHALL aparecer só quando `closed > 0` e abrir a tela "Encerrados", sem busca.
- **Busca:** a tela não SHALL ter busca.

#### Scenario: Um pendente e um ativo

- **WHEN** o responsável tem o contrato do Pedro aguardando a assinatura dele, com o motorista "João Pedro", e o da Ana ativo, com "Carlos Souza"
- **THEN** "Pendentes 1" mostra "Pedro" ("João Pedro", "Assinar") e, abaixo, "Ativos 1" mostra "Ana" ("Carlos Souza", "Ativo")

#### Scenario: Muitos ativos

- **WHEN** o responsável tem 6 ativos
- **THEN** a seção mostra 5 linhas e "Ver todos os 6 ativos", que abre "Ativos" sem busca

#### Scenario: Só encerrados

- **WHEN** o responsável tem 0 pendentes, 0 ativos e 3 encerrados
- **THEN** as seções "Pendentes" e "Ativos" não aparecem e o card "Encerrados" aparece

### Requirement: Vazio, erro e atualização

- **Sem contratos:** com os três totais em zero, a tela SHALL mostrar o estado vazio do app só com o título "Nenhum contrato ainda".
- **Primeira carga:** se falhar, a tela SHALL mostrar a tela de erro com "Tentar de novo".
- **Atualizar:** puxar para atualizar SHALL recarregar os totais e as duas seções.
- **Voltar:** ao voltar de um contrato ou de uma tela de grupo, a tela SHALL recarregar.

#### Scenario: Recusou e voltou

- **WHEN** o responsável abre o pendente pela tela, recusa e volta
- **THEN** a tela recarrega, o contrato sai de "Pendentes" e o card "Encerrados" passa a aparecer
