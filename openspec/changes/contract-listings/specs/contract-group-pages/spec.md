## Purpose

Define as telas paginadas de um grupo de contratos ("Pendentes", "Ativos" e "Encerrados"), que o motorista e o responsável abrem a partir das listas resumidas. Cobre a busca por responsável, que só existe em "Ativos" do motorista.

## ADDED Requirements

### Requirement: Conteúdo vem do back, na ordem do back

A tela de um grupo SHALL pedir `GET /api/contracts/me?group=<grupo>` página a página, com 20 itens por página. Ela SHALL mostrar os itens na ordem em que o back devolve, sem reordenar nem filtrar no app, e cada item com a linha de contrato (`contract-list-row`).

#### Scenario: Ativos do motorista

- **WHEN** o motorista abre "Ativos" e o back devolve Carla, Paula e Renata nessa ordem
- **THEN** a tela mostra as três linhas nessa mesma ordem

### Requirement: Cabeçalho e total

A tela SHALL ter o cabeçalho com voltar e o título do grupo: "Pendentes", "Ativos" ou "Encerrados". Em "Ativos", acima da lista, SHALL aparecer o total no plural: "{n} contratos ativos" ou "1 contrato ativo". O total vem do `totalElements` da busca atual.

#### Scenario: Total dos ativos

- **WHEN** o motorista abre "Ativos" e o back responde `totalElements = 19`
- **THEN** a tela mostra "19 contratos ativos"

### Requirement: Rolagem infinita e puxar para atualizar

Perto do fim da lista, a tela SHALL pedir a página seguinte enquanto `last` for falso, com um indicador no rodapé. Ela SHALL ignorar pedidos repetidos enquanto uma página estiver a caminho. Puxar para atualizar SHALL recarregar desde a primeira página, mantendo a busca atual. Uma falha ao pedir a página seguinte SHALL manter o que já está na tela e avisar pelo feedback do app.

#### Scenario: Segunda página

- **WHEN** o motorista tem 45 encerrados e rola até o fim da primeira página
- **THEN** a tela pede a página 1 e passa a mostrar 40 linhas

#### Scenario: Falha na página seguinte

- **WHEN** a página seguinte falha por falta de conexão
- **THEN** as linhas já carregadas continuam na tela e o app mostra o aviso de erro

### Requirement: Carregando, vazio e erro

- **Primeira carga:** enquanto ela não chega, a tela SHALL mostrar o esqueleto de lista do app.
- **Primeira carga falhou:** a tela SHALL mostrar a tela de erro do app com "Tentar de novo".
- **Grupo vazio, sem busca:** a tela SHALL mostrar só um título curto do grupo ("Nenhum contrato pendente", "Nenhum contrato ativo" ou "Nenhum contrato encerrado"), sem frase explicativa.

#### Scenario: Erro na primeira carga

- **WHEN** a primeira página de "Encerrados" falha
- **THEN** a tela mostra o erro com "Tentar de novo", e o toque recarrega

### Requirement: Busca por responsável só em Ativos do motorista

Só a tela "Ativos" aberta pelo motorista SHALL ter o campo de busca, com o placeholder "Buscar responsável". Nenhuma outra tela de grupo, nem a do responsável, SHALL ter busca.

- **Envio:** o texto SHALL ir no parâmetro `q`, cortado nas pontas, 300 ms depois da última tecla. Uma nova busca SHALL recomeçar da primeira página e descartar a resposta de uma busca anterior que chegar atrasada.
- **Campo vazio:** volta à lista sem `q`.
- **Busca sem resultado:** a tela SHALL mostrar "Nenhum responsável encontrado", em vez do título de grupo vazio.

#### Scenario: Busca sem acento

- **WHEN** o motorista digita "joao" em "Ativos"
- **THEN** a tela pede `group=ACTIVE&q=joao&page=0` e mostra os contratos do responsável "João Pedro"

#### Scenario: Busca pelo nome do aluno

- **WHEN** o motorista digita o nome de um aluno que não é nome de nenhum responsável
- **THEN** a tela mostra a mensagem de nenhum responsável encontrado

#### Scenario: Encerrados sem busca

- **WHEN** qualquer papel abre "Encerrados"
- **THEN** a tela não tem campo de busca
