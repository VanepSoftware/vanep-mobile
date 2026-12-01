## Why

A change do back `contract-generation` (vanep-api-java, VAN-31, fase 3 do spike "Propostas e Contratos") faz o aceite do responsável gerar o contrato na mesma transação: um contrato `AWAITING_SIGNATURES` com a foto dos itens, a van oferecida e um modelo versionado (D3 e D5 do spike). O PDF não sai mais nessa transação: um job do back o gera logo depois (em geral 1 a 2 s), e o documento do contrato ganha um estado (`PENDING`, `READY`, `FAILED`). Ela também muda as regras do aceite e do envio:

- `POST /api/clients/me/proposals/{token}/accept` passa a **exigir** `{"childDataConsent": true}` (LGPD art. 14) e o endereço pessoal do responsável, e recusa com códigos de erro tipados (`slot_taken`, `stale`, `expired`, `client_address_required`, `driver_pending`).
- O envio do motorista passa a exigir o endereço pessoal dele e as credenciais de transporte escolar em dia (`proposal.driver_address_required`, `proposal.credentials.invalid` com `failedCredentials`). Credencial que só espera a análise da Vanep não bloqueia mais o envio; ela segura o aceite do responsável (`awaitingCredentials`).
- Leituras novas: `GET /api/contracts/{token}` (com o estado do documento), `/summary` (as cláusulas em destaque, CDC art. 54 §4º, em qualquer estado do documento) e `/document` (o PDF, só com o documento `READY`; antes disso, 409 `contract.document.not_ready`).
- Push novo ao responsável, `CONTRACT_DOCUMENT_READY`, só quando o PDF atrasou (ficou pronto depois de uma falha ou mais de 60 s depois do aceite).

Hoje o app aceita a proposta sem corpo e não conhece os erros novos. Esta change leva o app ao contrato novo do back, mais as telas de contrato do estudo do canvas "Estudo · Contrato gerado no aceite (VAN-31)", do responsável e do motorista.

A referência de design é o artefato do claude.ai "Vanep — Telas Mobile", páginas **Responsável** e **Motorista**, seção "Estudo · Contrato gerado no aceite (VAN-31)", com a linha "Estudo · Documento do contrato gerando ou com falha (VAN-31)" (5a–5d) e o 9a–9b do motorista. A extração em texto de cada prancheta está em `/Users/joaojales/OpenBot/Shared/vanep/design/van-31-contrato-gerado-no-aceite.md`. Onde o canvas e o back discordam, valem o back e as decisões do `design.md`.

## What Changes

- **Dados do contrato**, num módulo novo `lib/modules/contracts/`: o contrato, os itens, o resumo das cláusulas em destaque e o PDF, lidos por um repositório só para os dois lados.
- **Responsável**
  - **Consentimento no aceite** (Estudo · 1): "Aceitar", no rodapé do detalhe e no cartão da proposta no chat, abre uma folha com a caixa de consentimento; o botão de confirmar só habilita com a caixa marcada, e o aceite manda `childDataConsent: true`. Antes, o app confere o endereço pela prontidão contratual.
  - **Proposta aguardando liberação** (Estudo · 1b): com `awaitingCredentials`, um aviso no topo e "Aceitar" desabilitado; "Pedir ajuste" continua liberado.
  - **Aceite recusado** (Estudo · 2a–2e): uma folha por código de erro, cada uma com texto e ações próprias.
  - **Detalhe do contrato** (Estudo · 3), **cláusulas em destaque** (3a), **revisão do contrato** dentro do app com o PDF (3b, 3c) e os estados do **PDF** (4a–4c).
  - **Documento em preparação**: enquanto o back gera o PDF, o detalhe avisa "Gerando o documento do contrato", consulta o contrato sozinho por uns 30 s e libera as cláusulas em destaque; revisar e assinar só com o documento pronto. Se o PDF demora ou falha, o detalhe diz que a Vanep avisa quando estiver pronto.
  - **"Proposta aceita"** diz que o contrato está sendo preparado e abre o contrato gerado ("Ver contrato"), e não mais "Em breve".
  - **Aba Vans**: a linha "Contrato" do detalhe da van abre o mesmo detalhe do contrato, no lugar da folha resumida de hoje.
- **Motorista**
  - **Montar proposta**: van com credencial que bloqueia aparece desativada, com o motivo e "Resolver" (7a); envio recusado pelas credenciais do próprio motorista lista quais são, com "Ver documentos" (7b); aviso quando uma credencial está só em análise (7c); aviso e envio desabilitado sem endereço pessoal (8d); a taxa de reserva diz "garante a vaga".
  - **Contrato recém-gerado** (Estudo · 9), aberto pela proposta aceita, também enquanto o PDF é gerado.
  - **Selos na lista de propostas** para as propostas travadas por credencial (7d), com `awaitingCredentials` e `pendingCredentials`, que o resumo da proposta do back já manda.
  - **Card de cadastro da Início** em 4 etapas (8c), com a conclusão de cada etapa vinda do back, o destino de cada uma, o envio para análise e a M0 · Documentos (fase 11); sai o card "Falta dizer onde você atende".
- **Em breve**: "Assinar contrato", "Recusar contrato" e a contagem de horas não são construídos; os botões abrem a página "Em breve" que já existe (assinatura é a VAN-32).
- **Consolidação (R06a)**: o `client_vans` para de ler contrato por conta própria (`ClientVanContract`, JSON cru, dinheiro em `double`, status em `String`) e passa a ler pelo domínio do `contracts`.
- **Dependência nova**: `pdfrx`, para a revisão do PDF dentro do app com controle de página.
- **Documentos do motorista abrem o PDF no app** (pedido do dono): "Abrir PDF" na conferência do envio e "Ver arquivo" no documento usam o mesmo visualizador, em vez do visualizador do sistema; o `open_filex` sai.

## Capabilities

### New Capabilities

- `contract-data`: ler o contrato, o resumo e o PDF; os enums de status, de cláusula e do estado do documento; as falhas.
- `client-proposal-accept`: consentimento, aguardando liberação e as recusas do aceite.
- `client-contract`: detalhe do contrato, cláusulas em destaque, o documento em preparação e as ações "Em breve".
- `contract-document`: revisão do contrato no app e o visualizador do PDF (aberto, carregando, falha, compartilhar, baixar).
- `driver-proposal-credentials`: as regras do montar proposta para vans, credenciais e endereço pessoal.
- `driver-contract`: o contrato recém-gerado para o motorista.
- `driver-home-registration`: o card de cadastro em 4 etapas, o envio para análise e a M0 · Documentos.
- `in-app-pdf-viewer`: o visualizador de PDF compartilhado e o uso dele no fluxo de documentos do motorista.

### Modified Capabilities

Nenhuma em `openspec/specs/` (ainda vazio). Esta change substitui, na change `service-request-proposal` (ainda não arquivada), o requisito de "Proposta aceita" em que "Revisar e assinar contrato" abre "Em breve", e o aceite sem corpo.

## Impact

**Módulo novo `lib/modules/contracts/`:** entidades, value objects, falhas, contrato de repositório, DTOs, datasource, implementação, use cases, container, cubits e páginas.

**Módulos alterados:**
- `negotiations`: `Proposal` ganha `contractToken`, `awaitingCredentials` e `pendingCredentials`; o aceite manda o consentimento; `NegotiationFailure` guarda o `code` do problema; as recusas do aceite e do envio passam a ser tipadas.
- `client_proposals`: o fluxo de aceite pelas duas entradas (rodapé e cartão do chat), a checagem do endereço, o aviso de aguardando liberação, as folhas de recusa e o link de "Proposta aceita" para o contrato; saem `confirmProposalAcceptance`, `acceptsOnOpen` e `loadAndAccept`.
- `driver_proposals`: o montar proposta (vans, credenciais, endereço, texto da taxa), os selos da lista e a proposta aceita com link para o contrato.
- `contract_readiness` e `auth`: só leitura, pelos use cases de domínio `FindContractReadiness` e `FindMyPersonalAddress`.
- `app.dart`: passa o callback `openPersonalAddress` ao `client_proposals` e ao `driver_proposals` (R02) e troca a entrada de aceite do chat.
- `core/domain` e `core/formatters`: recebem o `DocumentType` e o `documentTypeLabel` vindos do `driver_documents` (uma identidade de requisito só, decisão do dono), mais os textos de situação com gênero.
- `client_vans`: lê os contratos pelo `contracts` (R06a); a linha "Contrato" do detalhe da van abre o detalhe novo do contrato, e a folha antiga sai.
- `driver`: o card de cadastro.
- `driver_documents`: o `DocumentType` e o `documentTypeLabel` saem dele para o `core` (só troca de imports); o `LoadMyCompliance` é lido para a elegibilidade das vans; a abertura de PDF ("Abrir PDF", "Ver arquivo") passa para o visualizador compartilhado.
- `core/media`: `FileOpener` / `SystemFileOpener` saem quando ninguém mais usar.

**`Environment`:** `contractEndpoint(token)`, `contractSummaryEndpoint(token)`, `contractDocumentEndpoint(token)`.

**Localização:** todos os textos novos em `app_pt.arb` e `app_en.arb`.

**`pubspec.yaml`:** entra o `pdfrx` (a versão estável mais recente publicada há pelo menos duas semanas); sai o `open_filex` quando ninguém mais usar.

**Dependências:**

| Necessidade | Situação | Efeito aqui |
|---|---|---|
| Back da VAN-31 (pilha `VAN-31/*`, PRs #363–#369, com o PDF gerado por job) | PRs do vanep-api-java, ainda fora da `main` | O QA manual usa o back local; as pilhas do back e do app entram juntas, cada uma inteira de uma vez, então nenhuma versão do app precisa entender o documento sem estado |
| Selos de credencial na lista de propostas (7d) | `ProposalSummaryResponseDTO` já tem `awaitingCredentials` e `pendingCredentials` na pilha local do back (commit `[4/6]`) | A fase dos selos não está travada; segue a mesma regra de publicação do resto |
| Assinatura (VAN-32) | Não começou | "Assinar contrato" e "Recusar contrato" abrem "Em breve" |
| PRs abertas #207/#208 (VAN-89, contrato de erros) e #210 (VAN-116, vagas no montar proposta) | Abertas, fora da `main` | Por decisão do dono, esta change parte da `main` atual; quem entrar depois resolve os conflitos (ver `design.md`, Riscos) |

**Fora de escopo:** assinar e recusar o contrato, a contagem do prazo de assinatura, as linhas de comissão e "Você recebe" do montar proposta (fase 9 do spike), a lista de contratos dos dois lados (VAN-63), a navegação pelo push (VAN-100; o push `CONTRACT_DOCUMENT_READY` só aparece), gerar o PDF de novo pelo app (quem resolve é o sistema ou a equipe, pelo admin, VAN-125), o CPF mascarado das partes, as parcelas mês a mês, a idade do aluno no contrato, o aviso de que outra proposta será retirada ao assinar (fase 5 do spike).
