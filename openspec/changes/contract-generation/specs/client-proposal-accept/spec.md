## Purpose

Deixa o responsável aceitar a versão vigente da proposta com o consentimento parental que o back exige, confere o endereço antes, avisa quando o aceite está segurado pelos documentos do motorista, e explica cada recusa do aceite com o próximo passo dela. Canvas: Responsável · Estudo 1, 1b, 2a–2e e 5d.

## ADDED Requirements

### Requirement: O aceite manda o consentimento

`AcceptProposal` SHALL exigir um `ChildDataConsent`, e a requisição SHALL mandar `{"childDataConsent": true}`. Não SHALL existir jeito de chamar o aceite sem ele.

#### Scenario: Corpo do aceite

- **WHEN** o responsável confirma o aceite
- **THEN** o app faz `POST` de `{"childDataConsent": true}` em `/api/clients/me/proposals/{token}/accept`

### Requirement: As duas entradas do aceite passam pela mesma folha

O "Aceitar" do rodapé do detalhe da proposta e o "Aceitar" do cartão da proposta no chat SHALL levar ao mesmo fluxo: conferir o endereço (próximo requisito) e abrir a folha de consentimento. A entrada do chat SHALL abrir o detalhe da proposta com esse fluxo por cima e SHALL NOT aceitar sozinha ao abrir. `confirmProposalAcceptance`, `acceptsOnOpen` e `ProposalDetailCubit.loadAndAccept` SHALL ser removidos (R43).

#### Scenario: Aceitar pelo chat

- **WHEN** o responsável toca em "Aceitar" no cartão da proposta dentro da conversa
- **THEN** o detalhe da proposta abre com a folha de consentimento, e nada é aceito até ele confirmar

### Requirement: Endereço conferido antes do aceite

Antes de abrir a folha de consentimento, o app SHALL consultar a prontidão contratual do responsável (`FindContractReadiness`). Com o gap `ADDRESS`, o app SHALL abrir direto a folha "Endereço obrigatório" (requisito "Recusas do aceite"), sem a folha de consentimento. Se a consulta falhar, o app SHALL seguir para a folha de consentimento e deixar o back decidir.

#### Scenario: Sem endereço

- **WHEN** o responsável sem endereço pessoal toca em "Aceitar"
- **THEN** a folha "Endereço obrigatório" abre e nenhum aceite é enviado

#### Scenario: Prontidão indisponível

- **WHEN** a consulta da prontidão falha por rede
- **THEN** a folha de consentimento abre normalmente

### Requirement: Folha de consentimento

A folha SHALL ter o título "Aceitar proposta" e: Motorista (nome), Valor ("R$ 300/mês · 12x", pelo `formatInstallments`), Início ("1 fev 2027", pelo `formatCalendarDate`), e a caixa "Autorizo o compartilhamento de dados com o motorista", com a linha de apoio "Nome, escola e endereço, exclusivamente para a prestação do serviço (LGPD).". O "Aceitar" da folha SHALL ficar desabilitado até a caixa ser marcada; "Voltar" fecha a folha sem aceitar. Se o back responder `consentRequired` (400), a folha SHALL abrir de novo com a caixa desmarcada.

#### Scenario: Caixa desmarcada

- **WHEN** a folha abre
- **THEN** a caixa está desmarcada e "Aceitar" está desabilitado

#### Scenario: Aceite com sucesso

- **WHEN** a caixa está marcada, o responsável toca em "Aceitar" e o back aceita
- **THEN** o app abre "Proposta aceita", que diz que o contrato está sendo preparado

#### Scenario: Back pede o consentimento

- **WHEN** o back responde 400 `proposal.accept.consent_required`
- **THEN** a folha abre de novo com a caixa desmarcada

### Requirement: Proposta aguardando liberação

Com `awaitingCredentials` verdadeiro, o detalhe da proposta SHALL mostrar no topo o aviso "Aguardando liberação" — "O motorista está regularizando documentos." — e o "Aceitar" do rodapé e do cartão do chat SHALL ficar desabilitado. "Pedir ajuste" SHALL continuar liberado. O responsável SHALL NOT ver qual documento está pendente.

#### Scenario: Proposta segurada

- **WHEN** o responsável abre uma proposta `SENT` com `awaitingCredentials: true`
- **THEN** o aviso aparece, "Aceitar" está desabilitado e "Pedir ajuste" funciona

### Requirement: Recusas do aceite

Um aceite recusado SHALL abrir uma folha por `AcceptRejection`, sobre a proposta, e recarregar a proposta quando a folha fecha. `<dd/mm>` é sempre o `validUntil` da proposta.

| Recusa | Título | Texto | Ações |
|---|---|---|---|
| `slotTaken` | Horário já contratado | "<nome> já possui contrato assinado em um dos dias e trechos desta proposta. Solicite ao motorista uma nova versão sem esses horários." Com mais de um filho: "Um dos alunos já possui…" | Fechar · Pedir ajuste |
| `stale` | Proposta desatualizada | "Houve alterações desde o envio, como escola, endereço ou dias de <nome>, ou a van oferecida. Solicite uma nova versão ao motorista." | Fechar · Pedir ajuste |
| `expired` | Proposta expirada | "A validade terminou em <dd/mm>. O pedido permanece aberto por mais 3 dias para o envio de uma nova versão." | Fechar · Abrir conversa |
| `clientAddressRequired` | Endereço obrigatório | "O contrato identifica as partes pelo endereço. Cadastre o seu para concluir o aceite." | Agora não · Cadastrar |
| `driverPending` | Aceite indisponível | "O motorista está regularizando documentos. Se não for liberado até <dd/mm>, a proposta expira." | Fechar · Abrir conversa |

"Pedir ajuste" SHALL abrir a tela de ajuste que já existe. "Cadastrar" SHALL chamar o callback `openPersonalAddress` que o `app.dart` passa ao `client_proposals` (o formulário fica no `auth/presentation`, que o módulo não importa, R02) e, na volta, deixar o responsável na proposta, sem folha aberta. "Abrir conversa" SHALL abrir a conversa da negociação. Um código desconhecido SHALL manter o tratamento genérico de hoje, com o `detail` do back.

#### Scenario: Horário já contratado, um filho

- **WHEN** o back responde 409 `proposal.accept.slot_taken` para uma proposta do Pedro
- **THEN** a folha "Horário já contratado" cita o Pedro

#### Scenario: Vencida

- **WHEN** o back responde 409 `proposal.expired` para uma proposta com `validUntil` em 21/10
- **THEN** a folha "Proposta expirada" diz que a validade terminou em 21/10

#### Scenario: Endereço cadastrado depois da recusa

- **WHEN** o responsável toca em "Cadastrar", salva o endereço e volta
- **THEN** a proposta aparece de novo e "Aceitar" abre a folha de consentimento com a caixa desmarcada

#### Scenario: Código desconhecido

- **WHEN** o back responde 409 com um código que o app não conhece
- **THEN** o app mostra o `detail` do back, como hoje

### Requirement: "Proposta aceita" abre o contrato

"Proposta aceita" SHALL ter o título "Proposta aceita" e o subtítulo "Estamos preparando o seu contrato." (o PDF é gerado logo depois do aceite). Nas próximas etapas, entre "Aceite da proposta" e "Sua assinatura", SHALL aparecer a etapa "Documento do contrato". Com `contractToken`, a página SHALL acompanhar o documento com a mesma consulta automática do detalhe (D17: 1, 2, 3, 5, 8 e 13 s, só em primeiro plano) e a etapa SHALL seguir o estado dele: `PENDING` → etapa atual com "Leva só alguns segundos", spinner e "Gerando"; `READY` → etapa concluída com "Pronto", "Sua assinatura" vira a etapa atual e o subtítulo vira "Seu contrato está pronto para revisar e assinar."; consulta esgotada ou contrato que não pôde ser lido → etapa atual sem spinner, com "Está demorando mais que o normal. Avisamos quando ficar pronto."; `FAILED` ou desconhecido → etapa atual sem spinner, com "Houve um problema com o PDF e a equipe Vanep já está resolvendo. Avisamos quando ficar pronto.". O spinner SHALL NOT ficar na tela depois que a consulta para. Enquanto o detalhe do contrato está aberto por cima, a página SHALL pausar a consulta e ler o contrato de novo ao voltar. A etapa "Sua assinatura" SHALL NOT mostrar prazo nem "Faltam …": o prazo da assinatura conta do documento `READY` e é da VAN-32. O botão principal "Ver contrato" SHALL aparecer só quando a proposta aceita tem `contractToken`, e SHALL abrir o detalhe desse contrato, que em geral ainda está com o documento em preparação; "Assinar depois" continua. O detalhe de uma proposta `ACCEPTED` com `contractToken` SHALL mostrar "Ver contrato", que abre o mesmo detalhe.

#### Scenario: Sem prazo antes do PDF

- **WHEN** "Proposta aceita" abre logo depois do aceite, com o documento do contrato `PENDING`
- **THEN** a etapa "Sua assinatura" mostra só o rótulo, sem prazo nem "Faltam …"

#### Scenario: O PDF fica pronto com a página aberta

- **WHEN** "Proposta aceita" está aberta com o documento `PENDING` e uma consulta automática traz o documento `READY`
- **THEN** "Documento do contrato" fica concluída com "Pronto", sem spinner, "Sua assinatura" vira a etapa atual (sem prazo) e o subtítulo vira "Seu contrato está pronto para revisar e assinar."

#### Scenario: O PDF demora

- **WHEN** as consultas automáticas acabam e o documento continua `PENDING`
- **THEN** a etapa "Documento do contrato" para de girar e mostra "Está demorando mais que o normal. Avisamos quando ficar pronto."

#### Scenario: Logo depois do aceite

- **WHEN** o back aceita e o responsável toca em "Ver contrato" em "Proposta aceita"
- **THEN** o detalhe do contrato abre, com o aviso "Gerando o documento do contrato" enquanto o PDF não fica pronto

#### Scenario: Proposta aceita aberta de novo

- **WHEN** o responsável abre uma proposta aceita em "Encerradas"
- **THEN** "Ver contrato" abre o contrato dela
