## Why

Hoje o responsável e o motorista só chegam a um contrato por um caminho de cada vez: um push, a "Proposta aceita" ou a tela de alunos da van. Não existe lugar para ver todos os contratos. O atalho "Contratos" da Início do responsável e o segmento "Contratos" da aba Propostas do motorista abrem "Em breve".

A change do back `contract-listings` (vanep-api-java, stack `VAN-125/*`, PR 3, que atende a VAN-62/VAN-63) traz as duas rotas que faltavam:

- **`GET /api/contracts/me?group=PENDING|ACTIVE|CLOSED&q=&page=&size=`**: página do Spring (`content`, `last`, `totalElements`) com os contratos de quem chama (`CLIENT` ou `DRIVER`). Cada item traz:
  - `token`, `status`, `clientName`, `driverName`;
  - `dependentNames` (na ordem dos itens), `startsOn`, `endsOn`;
  - `signature` (`null` quando o contrato não tem documento, ou `{status, deadlineAt, cancelReason}`);
  - `closedAt`, preenchido só em `CLOSED`.
- **`GET /api/contracts/me/counts`**: devolve `{pending, active, closed}`.

Regras que vêm do back e o app não repete:

- **Grupos:** `PENDING` = `AWAITING_SIGNATURES`; `ACTIVE` = `SIGNED`, `ACTIVE`, `SUSPENDED`; `CLOSED` = `ENDED`, `TERMINATED`, `CANCELLED`. `SUPERSEDED` e contrato apagado nunca aparecem.
- **Ordem, sempre feita no back:**
  - `PENDING`: primeiro os que estão na vez de quem chama, depois o prazo mais próximo;
  - `ACTIVE`: nome da outra parte de A a Z, sem acento;
  - `CLOSED`: última atividade, da mais recente para a mais antiga.
- **Busca `q`:** só no nome do responsável ou do motorista, sem acento e sem diferenciar maiúscula. O nome do aluno não entra na busca (Caminho 1 do back).
- `ASSISTANT` e `ADMIN` recebem 403 `contract.me.not_party_role`.

Esta change leva o app às duas rotas e às telas de lista de contratos do motorista e do responsável. Com ela o atalho "Contratos" deixa de abrir "Em breve".

A referência de design é o artefato do claude.ai "Vanep — Telas Mobile" (versão `1797107068-fb17`):

- **Motorista:** `moto-contratos-1-lista`, `moto-contratos-1b-muitos` e `moto-contratos-1c-todos-ativos`;
- **Responsável:** `resp-contratos-1-lista` e `resp-contratos-1b-encerrados`.

Onde o canvas e o back discordam, valem o back e o `design.md`. Decisões do dono que mudam o canvas:

- Na lista do motorista, o título da linha é o nome do responsável, e os alunos ficam embaixo. Assim o título bate com a ordem A–Z do back.
- A busca existe só na tela "Todos os ativos" do motorista, com o placeholder "Buscar responsável". A aba Propostas não tem lupa.
- No grupo pendente, só "Assinar" (vez de quem vê) e "Aguardando" (todo o resto, inclusive `NOT_SENT`, `SEND_FAILED` e `FINISHING`).
- A linha de encerrado não mostra ano.
- Na lista do responsável, o título continua sendo o aluno, e o motorista fica embaixo.
- Rótulos de ativo: `SIGNED` e `ACTIVE` como "Ativo" no responsável e sem rótulo no motorista; `SUSPENDED` como "Suspenso" nos dois lados.

## What Changes

- **Domínio e dados dos contratos:** grupo, item da lista, contadores e página no módulo `contracts`. Vêm com a chamada às duas rotas `/me`, os endpoints no `Environment` e os use cases de listar e contar.
- **Linha de contrato:** uma regra só monta título, subtítulo, avatar e rótulo da linha por papel e por grupo. Ela é usada por todas as listas.
- **Telas de grupo:** "Pendentes", "Ativos" e "Encerrados" paginadas, com rolagem infinita e puxar para atualizar. A busca por responsável existe só em "Ativos" do motorista.
- **Motorista:** o segmento "Contratos" da aba Propostas passa a mostrar "Pendentes" e "Ativos" (prévia, com "Ver todos os {n} ativos"), além do card "Encerrados". Ele sai do "Em breve".
- **Responsável:** a tela "Contratos" mostra "Pendentes" e "Ativos" em seções separadas, como o segmento do motorista, e o card "Encerrados". O atalho "Contratos" da Início abre essa tela.
- Tocar numa linha abre o detalhe do contrato que já existe (`openContract`) com o papel de quem vê. Ao voltar, a lista é recarregada.

**Fora de escopo:**

- **Renovação:** o card "Renovação 2027" e o fluxo de renovação ficam fora.
- **Contrato nos itens de "Precisa de você" da Início do responsável:** "Contrato pronto para assinar", "Revisar e assinar" e "Renovação" seguem como estão. São dados de cenário da VAN-41.
- **Busca no responsável e nos pendentes ou encerrados do motorista:** fica fora.
- **Buscar pelo nome do aluno:** o back não suporta (Caminho 1).

## Capabilities

### New Capabilities

- `contract-list-row`: o que cada linha de contrato mostra, por papel e por grupo (título, subtítulo, avatar e rótulo).
- `contract-group-pages`: as telas paginadas de um grupo (pendentes, ativos e encerrados), com rolagem infinita, puxar para atualizar, vazio e erro, além da busca por responsável em "Ativos" do motorista.
- `driver-contracts-segment`: o segmento "Contratos" da aba Propostas do motorista.
- `client-contracts-screen`: a tela "Contratos" do responsável e o atalho da Início que a abre.

### Modified Capabilities

<!-- Nenhuma: não há specs arquivados em openspec/specs/. -->

## Impact

- **Módulo `contracts`:**
  - domínio: entidade do item, value objects do grupo, dos contadores e da página, use cases novos e dois métodos novos no `ContractRepository`;
  - dados: DTO do item, datasource e repositório;
  - apresentação: cubits e páginas das listas, e a linha de contrato.
- **`signature_rules.dart`:** a regra da vez passa a sair do `SignatureStatus`, para servir também ao item da lista, que só traz o status.
- **`core/environment`:** `myContractsEndpoint` e `myContractCountsEndpoint`.
- **`driver_proposals`:** o segmento "Contratos" do `DriverProposalsTab`.
- **`client_home`:** o toque no atalho `HomeShortcut.contracts`.
- **`app.dart`:** rotas das telas novas.
- **`lib/l10n`:** textos novos em pt e en.
- **Dependência:** a stack `VAN-125/*` do back. Ela ainda não está no GitHub nem no api.vanep.com.br, então o teste no aparelho usa o back local.
- **Issue no Genwork:** **VAN-63**.
