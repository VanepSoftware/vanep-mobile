## Why

A change do back `contract-signature` (vanep-api-java, VAN-32, fase 4 do spike de Propostas e Contratos) faz as duas partes assinarem o contrato gerado no aceite. O documento `READY` vai para um serviço de assinatura eletrônica (a Autentique), primeiro o responsável e depois o motorista, cada um com 48 h na sua vez. O back recebe o resultado e leva o contrato a `SIGNED`. Ela também traz a recusa pelo app, o cancelamento por prazo, por vaga já preenchida e pela equipe Vanep, e os avisos de cada passo. A pilha do back (`VAN-32/1` a `VAN-32/7`) está commitada; falta o QA no sandbox (tarefa 7.10 de lá), que esta change ajuda a fechar.

O que o app passa a usar:

- **`GET /api/contracts/{token}`** ganha o bloco `signature`:
  - `status`: `NOT_SENT`, `SEND_FAILED`, `AWAITING_CLIENT`, `AWAITING_DRIVER`, `FINISHING`, `SIGNED`, `CANCELLED`;
  - os horários `sentAt`, `clientSignedAt` e `driverSignedAt`, e o `deadlineAt` da parte da vez;
  - `signedPdfSha256` (nulo em `CANCELLED`), `sendFailureCode`, mais `cancelReason` e `refusalReason` quando o contrato caiu.

  Contrato criado pelo admin vem com `signature: null`. O `refusalNote` nunca vem para as partes.
- **`GET /api/contracts/{token}/signature-link`** devolve `{url, deadlineAt}` só para quem está na vez. Fora disso responde 409 com um `code`: `not_sent`, `send_failed`, `disabled`, `not_your_turn`, `already_signed` ou `not_awaiting`. O app abre o `url` no navegador do sistema, nunca em WebView.
- **`POST /api/contracts/{token}/refuse`** recebe `{reason, note}`, com os motivos de cada papel. Responde com o contrato atualizado, ou com 409, 422 ou 503 tipados.
- **`GET /api/contracts/{token}/document/signed[?v=]`** devolve o PDF com as duas assinaturas e o registro de autenticidade.
- **Pushes novos**, com o `contractToken` nos dados:
  - `CONTRACT_AWAITING_DRIVER_SIGNATURE`, ao motorista;
  - `CONTRACT_SIGNED`, às duas partes;
  - `CONTRACT_CANCELLED`: às duas partes, exceto na recusa, em que só a outra parte recebe.

Hoje o app mostra "Em breve" em "Assinar contrato" e "Recusar contrato", e o motorista não tem como assinar. Esta change leva o app ao contrato novo do back e às telas do estudo "Estudo · Assinatura do contrato (VAN-32)".

A referência de design é o artefato do claude.ai "Vanep — Telas Mobile":

- **Responsável:** `resp-estudo-as-1` a `-19`;
- **Motorista:** `moto-estudo-as-1` a `-12`;
- **Notas:** as notas `s-resp-estudo-as` e `s-moto-estudo-as`.

Onde o canvas e o back discordam, valem o back e o `design.md`.

## What Changes

- **Dados da assinatura**, no módulo `contracts` que a VAN-31 criou:
  - o bloco `signature` como entidade, com os enums de status, cancelamento e recusa (motivos por papel);
  - o link de assinatura, a recusa e o PDF assinado (com cache pela versão), lidos e enviados pelo mesmo `ContractRepository`.
- **Assinar (os dois lados):**
  - "Assinar", na revisão do contrato, pede o link e abre a página de assinatura no navegador do sistema (Custom Tabs, `SFSafariViewController`).
  - Ao voltar, o detalhe mostra "Confirmando sua assinatura" e consulta o contrato até o `signature.status` mudar. Se a consulta acaba sem mudança, mostra "Ainda não recebemos sua assinatura", com "Abrir a assinatura de novo" e "Atualizar".
  - Quando o navegador abre, a revisão fecha sozinha e o detalhe entra em "Confirmando". Os 409 que mudam o contrato também fecham a revisão e recarregam o detalhe.
  - Antes do envio ao serviço de assinatura (`NOT_SENT`), o app pede o link uma vez: o 409 `not_sent` mostra "Preparando a assinatura…" (consultando sozinho), e o 409 `disabled` mostra "Assinatura pelo app indisponível". Qualquer outra resposta só recarrega o contrato.
  - Sem conexão, aparece um aviso embaixo, sem sair da tela. O 409 `already_signed` leva ao "Finalizando".
- **Situação da assinatura no detalhe:**
  - o card do topo por estado: sua vez, aguardando a outra parte, confirmando, finalizando, assinado;
  - o prazo da vez ("Assine até 05/12 às 15:10") e as horas que faltam;
  - a seção "Assinaturas" no lugar de "Partes", com o estado de cada parte;
  - o rodapé de cada estado;
  - "Contrato assinado (PDF)" no lugar de "Contrato em PDF" quando o back tem o arquivo assinado.
- **Consulta automática** pelo mesmo `ContractDetailCubit` da VAN-31, com uma sequência por motivo: documento gerando, preparando a assinatura, confirmando e finalizando. Para em segundo plano e recomeça ao voltar.
- **Recusar (os dois lados):** uma folha com os motivos do papel e "Outro" com texto obrigatório (até 280 caracteres). Se o serviço está fora, o erro aparece dentro da folha e o motivo fica escolhido. "Já assinou" e "contrato mudou" fecham a folha e atualizam o contrato.
- **Contrato cancelado (os dois lados):**
  - **Layout:** um só, o da `resp-estudo-as-14`, para todos os motivos: recusa da outra parte, a própria recusa, o seu prazo, o prazo da outra parte, vaga já preenchida, equipe Vanep e equipe Vanep depois de o contrato já estar assinado. Cada motivo tem seu texto, linha do tempo, card azul e botões.
  - **Nomes:** primeiro nome dentro das frases, nome completo onde a pessoa é identificada.
  - **Sem data e hora** do cancelamento nem do prazo vencido: o back não as manda (decisão do dono em 04/12/2026).
  - **Ações:** "Buscar outro motorista", "Pedir novo orçamento", "Ver minhas vans", "Ver negociações" e "Falar com a equipe Vanep". A última abre "Em breve".
- **"Proposta aceita"**: a etapa "Sua assinatura" ganha "Faltam {n} h", vindo do `deadlineAt`.
- **Motorista:**
  - **Revisar e assinar:** usa a mesma revisão do responsável, com a caixa "Li e concordo".
  - **Recusar:** pode recusar antes da vez dele.
  - **Contrato assinado:** tem "Ver alunos da van".
- **Responsável:** "Falar com o motorista" abre a conversa do par, achada pelo `driverToken` na lista de conversas.
- **`core`**:
  - um abridor de página no navegador do app, extraído do abridor das páginas legais, que passa a usá-lo;
  - o cabeçalho de resultado (ícone grande, título, subtítulo) e a linha do tempo com bolinhas, extraídos da "Proposta aceita" (R06, R10b);
  - os formatadores de prazo ("05/12 às 15:10", "47 h").

## Capabilities

### New Capabilities

- `contract-signature-data`: o bloco `signature`, os enums, o link, a recusa, o PDF assinado e as falhas de cada rota.
- `contract-signing`: o fluxo de assinar dos dois lados, do "Assinar" ao "Confirmando", com preparando, indisponível, sem conexão e já assinado.
- `contract-signature-status`: o que o detalhe mostra em cada estado da assinatura (card, prazo, "Assinaturas", rodapé, PDF assinado) e a consulta automática.
- `contract-refusal`: a folha de recusa dos dois lados e as respostas do back.
- `contract-cancelled`: a tela do contrato cancelado, por motivo e por lado, e as ações dela.

### Modified Capabilities

Nenhuma em `openspec/specs/` (ainda vazio). Na change `contract-generation` (ainda não arquivada), esta change substitui:

- as ações "Em breve" de "Assinar contrato" e "Recusar contrato";
- a regra "Recusar contrato só com `ready`", que agora depende também do estado da assinatura;
- "Sua assinatura" sem prazo em "Proposta aceita";
- o detalhe do motorista sem assinatura.

## Impact

**Módulo `contracts`:**

- entidade `ContractSignature`, com value objects `SignatureStatus`, `ContractCancelReason`, `ContractRefusalReason` e `SignatureLink`;
- `Contract` ganha `signature`, `driverToken` e `createdAt`;
- novas falhas: `SignatureLinkFailure` e `ContractRefusalFailure`;
- 3 métodos novos no `ContractRepository`;
- use cases `FindSignatureLink`, `RefuseContract` e `DownloadSignedContractDocument`;
- DTOs, datasource, repositório e cache do PDF assinado;
- `ContractSigningCubit` e `ContractRefusalCubit`, mais a extensão do `ContractDetailCubit`, do mapeador e das páginas.

**Módulos alterados:**

- `client_proposals`: o "Faltam {n} h" em "Proposta aceita", recebido pelo `app.dart`;
- `core/ui`: cabeçalho de resultado e linha do tempo, extraídos;
- `core/legal`: passa a usar o abridor do navegador do app;
- `core/formatters`: prazo;
- `push_notifications`: só testes, para os tipos novos não abrirem o alvo `contract` (a navegação é a VAN-100);
- `app.dart`: as ações novas (assinar, recusar, buscar, novo orçamento, conversa, vans, alunos da van, negociações, "Em breve").

**`Environment`:** `contractSignatureLinkEndpoint(token)`, `contractRefuseEndpoint(token)` e `contractSignedDocumentEndpoint(token)`.

**Localização:** todos os textos novos em `app_pt.arb` e `app_en.arb`, inclusive os rótulos dos motivos de recusa e de cancelamento. O back devolve o enum, e o app traduz.

**`pubspec.yaml`:** nada novo. O `url_launcher` (`LaunchMode.inAppBrowserView`) já está lá.

**Dependências:**

| Necessidade | Situação | Efeito aqui |
|---|---|---|
| Back da VAN-32 (pilha `VAN-32/1` a `VAN-32/7`) | Commitada no vanep-api-java; QA no sandbox (7.10) pendente | O QA manual usa o back local com `VANEP_SIGNATURE_ENABLED=true` e o sandbox da Autentique. As duas pilhas entram juntas, e o QA do app fecha o 7.10 e o 7.11 do back |
| Data do cancelamento e prazo vencido | O bloco `signature` não tem `cancelledAt`, e o `deadlineAt` volta nulo no cancelado | Por decisão do dono, as telas de cancelado não mostram data nem hora. Nenhuma mudança no back |
| Navegação pelo toque no push | VAN-100 | Os pushes novos aparecem, mas tocar só abre o app |
| Lista de contratos das partes | VAN-63 | O cancelado por vaga preenchida leva à aba Vans, que já mostra o contrato que vale |

**Fora de escopo:**

- a navegação pelo push (VAN-100) e a lista de contratos (VAN-63);
- o "Precisa de você" da Início ligado a dados reais (o `ContractToSignItem` ainda vem do cenário);
- "Falar com a equipe Vanep" de verdade ("Em breve");
- lembretes de prazo e arrependimento (fases 8 e 10 do spike);
- o aviso "a proposta de outro motorista é retirada ao assinar" (fase 5);
- o selo de contrato cancelado nas listas de propostas, que continuam dizendo "Aceita" (fase 5 do back).
