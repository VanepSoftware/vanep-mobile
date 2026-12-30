## Purpose

Define o segmento "Contratos" da aba Propostas do motorista: um resumo com os pendentes, uma prévia dos ativos e a entrada para os encerrados. Ele substitui o "Em breve" de hoje.

## ADDED Requirements

### Requirement: O segmento mostra o resumo dos contratos

Com "Contratos" escolhido no seletor da aba Propostas, o motorista SHALL ver, nesta ordem:

1. **"Pendentes"**, com o total à direita do título e até 5 linhas do grupo pendente;
2. **"Ativos"**, com o total à direita do título e até 5 linhas do grupo ativo;
3. **o card "Encerrados"**.

Os totais SHALL vir de `GET /api/contracts/me/counts`, e as linhas da primeira página de cada grupo, na ordem do back. Uma seção com total zero SHALL ficar escondida. O card "Encerrados" SHALL aparecer só quando `closed > 0`. A aba Propostas não SHALL ter lupa de busca.

#### Scenario: Pendentes e ativos

- **WHEN** o motorista tem 2 pendentes, 3 ativos e 4 encerrados
- **THEN** o segmento mostra "Pendentes 2" com 2 linhas, "Ativos 3" com 3 linhas e o card "Encerrados"

#### Scenario: Sem pendentes

- **WHEN** o motorista tem 0 pendentes e 5 ativos
- **THEN** a seção "Pendentes" não aparece

### Requirement: Ver todos

Quando um grupo tiver mais de 5 contratos, o fim da seção SHALL mostrar "Ver todos os {n} ativos" ou "Ver todos os {n} pendentes", que abre a tela do grupo (`contract-group-pages`). O card "Encerrados" SHALL abrir a tela "Encerrados".

#### Scenario: Muitos ativos

- **WHEN** o motorista tem 19 ativos
- **THEN** a seção mostra 5 linhas e "Ver todos os 19 ativos", que abre "Ativos" com a busca por responsável

### Requirement: Sem contratos

Com os três totais em zero, o segmento SHALL mostrar o estado vazio do app só com o título "Nenhum contrato ainda", sem frase explicativa.

#### Scenario: Motorista novo

- **WHEN** `counts` devolve `{pending: 0, active: 0, closed: 0}`
- **THEN** o segmento mostra o estado vazio, sem seções nem card

### Requirement: Carga, erro e atualização

- **Carga:** o segmento SHALL carregar só quando for escolhido pela primeira vez. Enquanto carrega, mostra o esqueleto do app. Se falhar, mostra a tela de erro com "Tentar de novo".
- **Atualizar:** puxar para atualizar na aba, com "Contratos" escolhido, SHALL recarregar os totais e as duas prévias.
- **Voltar:** ao voltar de um contrato ou de uma tela de grupo, o segmento SHALL recarregar.
- **Negociações:** trocar de segmento não SHALL perder o estado já carregado de Negociações.

#### Scenario: Voltar de um contrato assinado

- **WHEN** o motorista abre um pendente pelo segmento, assina e volta
- **THEN** os totais e as prévias são recarregados
