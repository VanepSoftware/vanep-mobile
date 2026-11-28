## Purpose

Aplica a regra nova de envio no montar proposta do motorista: ele envia enquanto o que falta depende da Vanep (credencial em análise), fica bloqueado enquanto depende dele (ausente, recusada ou vencida sem envio novo) e precisa de endereço pessoal, porque ele vai no contrato. Mostra também, na lista, as propostas travadas por credencial. Canvas: Motorista · Estudo 7a, 7b, 7c, 7d, 8d.

## ADDED Requirements

### Requirement: Nome e situação do documento

O nome de um documento SHALL vir do `documentTypeLabel` (movido para `lib/core/formatters/`, design D5). O texto "<documento> <situação>" SHALL vir de mensagens do ARB com `select` pelo `DocumentType`, para concordar em gênero ("Vistoria vencida", "CRLV vencido", "Certidão recusada", "Autorização escolar pendente", "Vistoria em análise"). Nenhum módulo SHALL montar esse texto concatenando nome e situação.

#### Scenario: Masculino e feminino

- **WHEN** o CRLV e a vistoria estão vencidos
- **THEN** os textos são "CRLV vencido" e "Vistoria vencida"

### Requirement: Elegibilidade da van no montar proposta

O montar proposta SHALL carregar o compliance do motorista (`LoadMyCompliance`) com as vans e derivar, por van, `eligible`, `awaitingReview(reasons)` ou `blocked(reasons)` com uma função pura só (design D6). No seletor de van:

- uma van `eligible` ou `awaitingReview` SHALL ser selecionável, com a linha de vagas como hoje;
- uma van `blocked` SHALL ficar desativada, com o primeiro motivo ("Vistoria vencida") e a ação "Resolver", que abre Documentos; embaixo da lista, "Só vans com documentos em dia podem ir na proposta.".

#### Scenario: Vistoria vencida

- **WHEN** a `VEHICLE_INSPECTION` da Sprinter está `EXPIRED` sem envio pendente
- **THEN** a Sprinter fica desativada com "Vistoria vencida" e "Resolver"

#### Scenario: Vistoria em análise

- **WHEN** a `VEHICLE_INSPECTION` da Sprinter está `EXPIRED`, mas um envio novo está `PENDING`
- **THEN** a Sprinter é selecionável

#### Scenario: Compliance indisponível

- **WHEN** a requisição do compliance falha
- **THEN** todas as vans continuam selecionáveis e o back decide no envio

#### Scenario: Van da versão anterior ficou bloqueada

- **WHEN** o motorista abre uma nova versão da proposta, a van da versão anterior está `blocked` e o compositor escolhe sozinho outra van liberada
- **THEN** o topo do formulário mostra um aviso de atenção "A <van anterior> ficou indisponível (<motivo>). A proposta vai com a <van nova>.", com o nome da van no formato do seletor e o motivo pela mesma frase com gênero ("vistoria vencida")

#### Scenario: Motorista escolhe outra van

- **WHEN** o aviso de troca está na tela e o motorista escolhe outra van no seletor
- **THEN** o aviso some

### Requirement: Aviso de credencial em análise

Quando a van escolhida ou as credenciais do próprio motorista estão `awaitingReview`, o montar proposta SHALL mostrar no topo "<documento> em análise", sem o nome da van ("Vistoria em análise"), — "Você pode enviar. A família só poderá aceitar quando a Vanep liberar o documento." — e "Enviar proposta" SHALL continuar habilitado. Com mais de um documento em análise, o título SHALL ser "Documentos em análise".

#### Scenario: Envio com vistoria em análise

- **WHEN** a vistoria da Sprinter está em análise e o motorista envia
- **THEN** a proposta é enviada

### Requirement: Envio bloqueado pelas credenciais do motorista

Quando o envio volta `SendCredentialsInvalid` (subtipo de `SendRejection`), o app SHALL abrir a folha "Proposta não enviada" — "Estes documentos dependem de você. Envie a versão nova para poder mandar a proposta:" — listando cada credencial recusada pelo back numa linha: no título, a situação quando o compliance carregado souber ("Vistoria vencida", "Certidão criminal recusada", pelas mensagens com gênero do requisito "Nome e situação do documento") ou só o nome do documento (`documentTypeLabel`); embaixo, a van ("Sprinter · SDF4E21") para documento de van, ou "Documento pessoal". Se a lista vier vazia (o back citou só requisitos que o app não conhece), a folha SHALL mostrar um texto genérico, sem lista. Ações: "Fechar" e "Ver documentos". O rascunho SHALL ser mantido.

#### Scenario: Duas credenciais recusadas

- **WHEN** o back responde 422 `proposal.credentials.invalid` com `["CRIMINAL_RECORD", "VEHICLE_INSPECTION"]`
- **THEN** a folha lista "Certidão criminal recusada" com "Documento pessoal" embaixo, e "Vistoria vencida" com "Sprinter · SDF4E21" embaixo

#### Scenario: Rascunho mantido

- **WHEN** o motorista fecha a folha
- **THEN** todos os campos da proposta estão como antes do envio

### Requirement: Endereço pessoal obrigatório para enviar

O montar proposta SHALL consultar `FindMyPersonalAddress` (`auth/domain`) ao abrir e ao voltar do formulário de endereço. Sem endereço, SHALL mostrar no topo "Cadastre seu endereço para enviar" — "Ele vai no contrato para identificar você." — com "Cadastrar endereço", e "Enviar proposta" SHALL ficar desabilitado. "Cadastrar endereço" SHALL chamar o callback `openPersonalAddress` que o `app.dart` passa ao `driver_proposals` (R02). Se a consulta falhar, o envio SHALL continuar habilitado e o back decide. Se o envio voltar `SendDriverAddressRequired`, o mesmo aviso SHALL aparecer.

#### Scenario: Endereço cadastrado

- **WHEN** o motorista toca em "Cadastrar endereço", salva e volta
- **THEN** o aviso some e "Enviar proposta" fica habilitado

### Requirement: Texto da taxa de reserva

O campo da taxa de reserva no montar proposta (`ComposerMoneyField`, rótulo `proposalDetailEnrollmentFee`, compartilhado com o detalhe do responsável) SHALL ganhar a linha de apoio "Garante a vaga.", numa chave própria do montar proposta; o rótulo compartilhado SHALL NOT mudar. Nenhum texto SHALL dizer que a taxa é abatida da primeira parcela.

#### Scenario: Taxa no montar proposta

- **WHEN** o motorista vê o campo da taxa de reserva
- **THEN** a linha de apoio diz "Garante a vaga." e o detalhe do responsável continua igual

### Requirement: Propostas travadas por credencial na lista

A lista de propostas do motorista SHALL ler `awaitingCredentials` e `pendingCredentials` do resumo da proposta (o back já manda). Uma proposta com credencial pendente que depende do motorista (`inReview: false`) SHALL ir para "Pendentes" com o selo "<documento> · reenvie"; uma proposta em que todas as pendentes estão `inReview: true` SHALL ficar em "Aguardando resposta" com o selo "<documento> em análise". Com mais de uma credencial, o selo SHALL citar primeiro a que depende do motorista (se houver; senão, a primeira) e "+n", em que n conta as demais.

#### Scenario: Travada por certidão

- **WHEN** o resumo tem `pendingCredentials: [{requirement: CRIMINAL_RECORD, inReview: false}]`
- **THEN** o card fica em "Pendentes" com "Certidão criminal · reenvie"

#### Scenario: Esperando a Vanep

- **WHEN** o resumo tem `pendingCredentials: [{requirement: VEHICLE_INSPECTION, inReview: true}]`
- **THEN** o card fica em "Aguardando resposta" com "Vistoria em análise"
