## Context

A motivação, o escopo e as dependências estão no `proposal.md`. Os requisitos estão nos specs desta change.

Estado atual do app que molda o desenho, depois da VAN-31 (change `contract-generation`, toda na `main`):

- **`contracts`** é dono do contrato:
  - `Contract`, `ContractItem`, `ContractDocumentInfo` (com `availability` e `readyVersion`), `ContractSummary`;
  - `ContractStatus`, `ContractFailure` (`network`, `notFound`, `forbidden`, `documentNotReady`, `unexpected`);
  - o `ContractRepository` com `findContract`, `findSummary`, `downloadDocument` e `findContractsOfLink`;
  - o cache do PDF por token e `pdfSha256`.
- **`ContractDetailCubit`** carrega o contrato e o resumo e consulta o contrato sozinho com o documento `PENDING`:
  - esperas de 1, 2, 3, 5, 8 e 13 s, injetáveis;
  - `pause`/`resume` pelo `ContractDocumentLifecycle`, que observa o ciclo de vida do app;
  - `refresh` sem reiniciar a sequência;
  - estado "demorando" quando a sequência acaba.
- **`buildContractDetailView`** é o mapeador puro do detalhe, para os dois lados: `ContractDocumentView`, aviso, rodapé, linha do PDF, `showsSignActions`. A página só lê o que ele devolve.
- **Revisão** (`ContractReviewPage` + `ContractReviewCubit`): a caixa "Li e concordo" só habilita depois da última página, e "Assinar contrato" só habilita marcada. Hoje abre "Em breve" (`app.dart`, `openContractReview`). "Recusar contrato" do detalhe também abre "Em breve". O motorista não tem revisão: abre só o PDF, sem a caixa.
- **"Proposta aceita"** recebe um `AcceptedDocumentStep` montado no `app.dart` a partir do `ContractDetailCubit`. A etapa "Sua assinatura" não tem prazo (VAN-31, 7.5d).
- **`url_launcher`** já está no `pubspec`. O `UrlLauncherLegalPageOpener` (`core/legal`) abre páginas com `LaunchMode.inAppBrowserView` (Custom Tabs no Android, `SFSafariViewController` no iOS) e trata `PlatformException` como `false`.
- **`push_notifications`**: `pushNavigationTargetFrom` lê o `type` em minúsculas. O back manda o nome do enum (`CONTRACT_SIGNED`…), que não está em `contractPushTypes`, então tocar só abre o app (VAN-100).
- **Navegação reaproveitável** (`app.dart`):
  - `openDriverSearch`, `openQuoteRequest(driverToken)` e `openClientProposals`;
  - a aba Vans do responsável e a aba Propostas do motorista;
  - `openDriverVans` e `openDriverVanStudents(van)`;
  - `openConversationChat`. A conversa é do par responsável–motorista (`ConversationResponseDTO` traz `driverToken`) e é listada por `ListMyConversations`;
  - `VanepComingSoonPage`.
- **`core/ui`** já tem `VanepNoticeBanner` (tons `attention` e `info`, `leading`, ação), `VanepPrimaryButton` (`leading` e desabilitado neutro), `VanepSheet`, `VanepExpiryChip`, `VanepFeedback`, `VanepSection` e `VanepStepsCard`. O cabeçalho de resultado (ícone num círculo, título, subtítulo) e a linha do tempo de "Próximas etapas" existem só dentro de `proposal_accepted_page.dart`.

Fatos do back em que o desenho se apoia (vanep-api-java, pilha `VAN-32/*`, commit `[7/7]`):

- **`ContractResponseDTO.signature`:**
  - campos: `status`, `sendFailureCode`, `sentAt`, `clientSignedAt`, `driverSignedAt`, `deadlineAt`, `signedPdfSha256` (sempre `null` em `CANCELLED`), `cancelReason`, `refusalReason` e `refusalNote` (este sempre `null` para as partes);
  - contrato do admin: `signature: null`;
  - ordem fixa das assinaturas: responsável, depois motorista. `AWAITING_DRIVER` só existe com `clientSignedAt`; `FINISHING` só com as duas assinaturas;
  - `deadlineAt` é o prazo da vez: o do responsável em `AWAITING_CLIENT`, o do motorista em `AWAITING_DRIVER`, e `null` em `NOT_SENT`, `FINISHING`, `SIGNED` e `CANCELLED`;
  - `FINISHING` dura cerca de 1 min (o back espera 1 min depois da última assinatura antes de baixar os arquivos) e vira `SIGNED`, ou `CANCELLED` com `SLOT_TAKEN`, sozinho;
  - para qualquer contrato que não está `AWAITING_SIGNATURES` nem `CANCELLED`, o status é `SIGNED`.
- **`ContractResponseDTO`** já traz `driverToken`, `clientToken` e `createdAt` (o instante do aceite), que o app ainda não lê.
- **`cancelReason`:** `CLIENT_REFUSED`, `DRIVER_REFUSED`, `SIGNATURE_EXPIRED`, `SLOT_TAKEN` ou `ADMIN_CANCELLED`. Não há data do cancelamento na resposta.
- **`refusalReason`:**
  - do responsável: `FOUND_ANOTHER_TRANSPORT`, `NO_LONGER_NEEDED`, `DISAGREE_WITH_TERMS`;
  - do motorista: `NO_SEATS`, `CANNOT_SERVE_ROUTE`;
  - dos dois: `WRONG_CONTRACT_DATA` e `OTHER`.
- **`GET …/signature-link`** (só as partes; o admin leva 403), conferido nesta ordem:
  1. 404 `contract.not_found`;
  2. 409 `contract.signature.not_awaiting`;
  3. 409 `contract.signature.not_sent`, `contract.signature.send_failed`, ou `contract.signature.disabled` com a flag `CONTRACT_SIGNATURE` desligada para o motorista (VAN-169);
  4. 409 `contract.signature.already_signed` em `FINISHING`;
  5. 409 `contract.signature.not_your_turn`;
  6. 200 `{url, deadlineAt}`.

  O link é o mesmo até o fim do prazo. O próprio link não assina: a página pede o código do e-mail ou o login de quem assina.
- **`POST …/refuse` `{reason, note}`:**
  - 200 com o contrato atualizado;
  - 422 `contract.refusal.reason_not_allowed` e 422 `contract.refusal.note_required` (só com `OTHER`; com outro motivo o texto é ignorado);
  - 400 de validação (`note` com mais de 280 caracteres, `reason` nulo);
  - 409 `contract.signature.not_awaiting`;
  - 409 `contract.signature.disabled`, quando nunca foi enviado e a assinatura está desligada;
  - 409 `contract.refusal.already_signed`;
  - 503 `contract.signature.provider_unavailable`.

  Antes de recusar, o back confere as assinaturas no provedor. Sem envio, a recusa não consulta o provedor. O motorista recusa a qualquer momento antes de assinar; o responsável, até assinar.
- **`GET …/document/signed[?v=]`:** os bytes do PDF assinado; 409 `contract.signature.not_signed` sem arquivo assinado. O original continua em `/document`.
- **Pushes**, com `type` igual ao nome do enum e `contractToken` nos dados:
  - `CONTRACT_AWAITING_DRIVER_SIGNATURE`, ao motorista, quando o responsável assina. O responsável não recebe push da própria assinatura;
  - `CONTRACT_SIGNED`, às duas partes;
  - `CONTRACT_CANCELLED`, às duas partes, exceto na recusa, em que só a outra parte recebe.
- **E-mail na vez de cada um:** quem manda é o serviço de assinatura, e o primeiro chega ao responsável no envio. A Vanep manda e-mail só no assinado e no cancelado.

## Goals / Non-Goals

**Goals:**

- Um dono para cada fato (R06a):
  - `ContractSignature` é dono do estado da assinatura;
  - o domínio é dono de "de quem é a vez" e de "quem pode recusar" (D2);
  - o `ContractDetailCubit` é dono do contrato em tela e da consulta automática;
  - o mapeador é dono do que cada estado mostra.
- Nenhuma regra do back reimplementada além do que a tela precisa para decidir botões. O back continua mandando, e cada 409 vira um recarregamento.
- Cada fase compila e passa no lint e nos testes sozinha.

**Non-Goals:**

- Chamar o serviço de assinatura direto, guardar o link ou mostrar o link fora da hora de abrir.
- Data e hora do cancelamento (o back não manda; decisão do dono em 04/12/2026).
- Navegação pelo push (VAN-100), lista de contratos (VAN-63), "Falar com a equipe Vanep".

## Decisions

### D1. A assinatura é parte do contrato, no módulo `contracts`

- **Entidade:** `ContractSignature` (abstrata), com:
  - `status` (`SignatureStatus?`, desconhecido → `null`);
  - `sentAt`, `clientSignedAt`, `driverSignedAt` e `deadlineAt` (`DateTime?`);
  - `signedPdfSha256` (`String?`);
  - `cancelReason` (`ContractCancelReason?`);
  - `refusalReason` (`ContractRefusalReason?`).

  O `refusalNote` não é lido: o back nunca o manda às partes.
- **`Contract` ganha:** `ContractSignature? signature` (nulo no contrato do admin), `driverToken` e `createdAt`. São campos que o back já manda, usados no "Pedir novo orçamento", na conversa e na etapa "Aceite da proposta".
- **Value objects:**
  - `SignatureStatus` (`fromApi`);
  - `ContractCancelReason` (`fromApi`);
  - `ContractRefusalReason` (`fromApi`, `apiName` e `isAllowedFor(ContractViewer)`). A lista por papel é a do back (D8 de lá), e uma linha de teste confere cada motivo;
  - `SignatureLink` (`Uri url`, `DateTime? deadlineAt`);
  - `ContractRefusal` (motivo + texto, com a validação do D11).
- **Falhas:**
  - `SignatureLinkFailure`: `notSent`, `sendFailed`, `disabled`, `notYourTurn`, `alreadySigned`, `notAwaiting`, `network`, `notFound`, `forbidden`, `unexpected`;
  - `ContractRefusalFailure`: `alreadySigned`, `notAwaiting`, `providerUnavailable`, `disabled`, `reasonNotAllowed`, `noteRequired`, `noteTooLong`, `notFound`, `forbidden`, `network`, `unexpected`;
  - `ContractFailure` ganha `signedDocumentNotReady` (o 409 `not_signed`).
- **Repositório:** `ContractRepository` ganha:
  - `findSignatureLink(token)`;
  - `refuse(token, ContractRefusal)`, que devolve o `Contract` atualizado;
  - `downloadSignedDocument(token, version)`.

  Use cases: `FindSignatureLink`, `RefuseContract`, `DownloadSignedContractDocument`.
- **Cache do PDF assinado:** fica no mesmo cache, em subpastas separadas por variante (`original/<safeToken>/<safeVersion>` e `signed/<safeToken>/<safeVersion>`), para nunca colidir nem servir o original no lugar do assinado.

*Alternativa rejeitada:* um módulo `contract_signature`. A assinatura não vive sem o contrato, e o detalhe precisa dos dois juntos. Dois módulos obrigariam o detalhe a juntar duas fontes do mesmo contrato (R06a).

### D2. "De quem é a vez" e "quem pode recusar" ficam no domínio

São funções puras sobre `ContractSignature` e `ContractViewer`, em `contracts/domain/`:

| Função | Regra |
|---|---|
| `signatureTurnOf(signature)` | `AWAITING_CLIENT` → responsável; `AWAITING_DRIVER` → motorista; o resto → ninguém |
| `isViewerTurn(signature, viewer)` | a vez é de quem lê |
| `hasViewerSigned(signature, viewer)` | `clientSignedAt` ou `driverSignedAt` de quem lê |
| `canViewerRefuse(signature, viewer)` | status `NOT_SENT`, `SEND_FAILED`, `AWAITING_CLIENT` ou `AWAITING_DRIVER`, e quem lê não assinou (o motorista recusa mesmo antes da vez dele) |
| `hasSignatureSendFailed(signature)` | verdadeiro quando `status == SEND_FAILED` |
| `signatureSendFailureScopeOf(signature, viewer)` | `null` fora de `SEND_FAILED`; em `SEND_FAILED`, classifica em `viewerEmail`, `otherParty` ou `technical` conforme `sendFailureCode` e papel |
| `missedDeadlineParty(signature)` | no `SIGNATURE_EXPIRED`: o responsável, se `clientSignedAt` é nulo; senão o motorista |
| `wasCancelledAfterSigning(signature)` | `ADMIN_CANCELLED` com `clientSignedAt` e `driverSignedAt`. O back só deixa o admin cancelar com as duas assinaturas depois de o contrato estar `SIGNED` (no `FINISHING` ele responde 409), então esse par só existe num contrato que já valia (D12) |

O mapeador e os cubits leem essas funções. Nenhum widget compara status. O back continua mandando, e um 409 do back vale mais que a regra local (D3).

### D3. Cada resposta do back vira um caminho na tela

**Link de assinatura** (`ContractSigningCubit`, D4):

| Resposta | O app |
|---|---|
| 200 | abre o `url` no navegador do app (D4) e o detalhe entra em "Confirmando" (D6) |
| 409 `not_sent` | detalhe em "Preparando a assinatura" (D5) |
| 409 `send_failed` | detalhe na tela exclusiva de falha de envio (D12b) |
| 409 `disabled` | detalhe em "Assinatura ainda não liberada" (D5) |
| 409 `already_signed` | aviso "Você já assinou este contrato. Estamos finalizando; a tela se atualiza sozinha." e recarrega (vira "Finalizando") |
| 409 `not_your_turn`, `not_awaiting` | recarrega, sem mensagem: a tela passa a mostrar o estado novo |
| 403, 404 | recarrega; a leitura também volta 403/404, e o detalhe mostra o mesmo que a VAN-31 mostra para um contrato que não abre (`ContractDetailStatus.unavailable`). Para isso, o `refresh` passa a tratar 403/404 como o `load` já trata |
| sem resposta | aviso "Sem conexão. Confira a internet e toque em Assinar de novo." com "Tentar de novo", sem sair da tela (`as-13`) |
| outro | aviso genérico de erro, sem sair da tela |

**Da revisão de volta ao detalhe.** A revisão fica empilhada em cima do detalhe, e quem mostra o estado da assinatura é o detalhe. Por isso, quando o pedido feito na revisão muda o que o detalhe deve mostrar, a revisão fecha sozinha e devolve um `ContractReviewExit` ao detalhe, como o visualizador do PDF já faz com o `ContractDocumentExit` (VAN-31):

| Na revisão | A revisão | O detalhe, ao receber |
|---|---|---|
| 200 e o navegador abriu | fecha com `signingOpened` | `startConfirming()` (D6) |
| 409 `not_your_turn`, `not_awaiting`, `send_failed`, 403, 404 | fecha com `contractChanged` | `refresh()`, sem mensagem (403/404 como na linha acima) |
| 409 `already_signed` | fecha com `alreadySigned` | `refresh()` e o aviso "Você já assinou…" |
| sem resposta, navegador não abriu, outro erro | continua aberta, com o aviso embaixo | nada |
| preparando, indisponível | continua aberta, com o card (D5) | nada |

No detalhe ("Abrir a assinatura de novo"), as mesmas respostas valem sem fechar nada: o próprio detalhe entra em "Confirmando", recarrega ou mostra o aviso. O `app.dart` liga a volta da revisão ao detalhe, como já faz com o `refreshContractAfter`.

**Recusa** (`ContractRefusalCubit`, D11):

| Resposta | O app |
|---|---|
| 200 | fecha a folha e entrega o contrato devolvido ao `ContractDetailCubit` (`showContract`), sem um `GET` a mais; a tela vira o cancelado "você recusou" |
| 503 `provider_unavailable`, sem resposta | erro dentro da folha, com o motivo mantido e "Tentar de novo" (`as-12`). Só o 503 garante "Nada mudou no contrato"; sem resposta ou erro inesperado orientam atualizar o contrato para conferir o estado |
| 409 `already_signed` | fecha a folha, recarrega o contrato e avisa "Você já assinou este contrato, então ele não pode mais ser recusado." |
| 409 `not_awaiting` | fecha a folha, recarrega e avisa "Este contrato não aguarda mais assinatura. Atualizamos a tela." |
| 409 `disabled` | fecha a folha, recarrega e avisa "A recusa pelo app não está disponível para este contrato." (o botão não aparece nesse estado; é defesa) |
| 403, 404 | fecha a folha e recarrega o detalhe (que vai para `ContractDetailStatus.unavailable`) |
| 422 `note_required`, 400 do `note` | erro no campo de texto |
| 422 `reason_not_allowed` | erro específico dentro da folha pedindo para escolher outro motivo, sem oferecer "Tentar de novo" até trocar a escolha |
| outro | erro genérico dentro da folha (sem afirmar que nada mudou) |

**PDF assinado:**

- o 409 `not_signed` fecha o visualizador e o detalhe recarrega, como o `documentNotReady` da VAN-31;
- a falha de rede cai no erro de conexão do visualizador que já existe.

### D4. A página de assinatura abre no navegador do app, nunca em WebView

- **Abridor:** `core/browser/in_app_browser_opener.dart`, com `InAppBrowserOpener.open(Uri)` → `Future<bool>`. Usa `LaunchMode.inAppBrowserView` e trata `PlatformException` como `false`. Ele sai do `UrlLauncherLegalPageOpener`, que passa a delegar para ele (R06). A página legal não muda de comportamento.
- **Por que não WebView:** o login com Google da página de assinatura não funciona em WebView, e a página é de outro domínio (o back, D5 de lá).
- **Abertura falhou** (`false`): aviso "Não deu para abrir a assinatura. Tente de novo." e nada de "Confirmando".
- **Quem chama:** o `ContractSigningCubit` (`requestSignature()`), único dono do pedido do link e da abertura. Ele expõe `idle`, `loading` (botão com spinner) e `failed(failure)`, além de um evento de "abriu". Na revisão, "abriu" fecha a página com `ContractReviewExit.signingOpened`, e o detalhe chama `ContractDetailCubit.startConfirming()` (D3). No detalhe ("Abrir a assinatura de novo"), a página chama `startConfirming()` direto. O `ContractSigningCubit` vive na revisão (assinar) e no detalhe, com o mesmo token.
- **O link nunca é guardado** nem mostrado. Cada toque pede de novo, porque a vez pode ter mudado.

### D5. Antes do envio: preparando ou indisponível

O back só envia o contrato ao serviço de assinatura segundos depois de o PDF ficar `READY`, e não envia nada com a assinatura desligada. Nos dois casos, o status é `NOT_SENT`.

- **Pedido do link:** quando o contrato carrega com documento `ready` e `signature.status == NOT_SENT`, o `ContractDetailCubit` pede o link uma vez (`FindSignatureLink`), nos dois lados. O pedido só serve para saber em qual dos dois casos o contrato está; o `url` nunca é aberto nem guardado:
  - `not_sent`: estado `preparing`, com consulta automática (D7);
  - `disabled`: estado `signingUnavailable`, sem consulta;
  - falha de rede: trata como `preparing`, e a próxima consulta automática pede o link de novo. Sem isso, uma rede instável na primeira tentativa num ambiente com a assinatura desligada mostraria "demorando" para sempre, em vez de "indisponível";
  - qualquer outra resposta (200, `not_your_turn`, `not_awaiting`, `already_signed`, 403, 404): o contrato mudou entre a leitura e o pedido (o back enviou nesse meio-tempo). O cubit descarta a resposta e recarrega o contrato uma vez, e a tela segue o status novo.
- **Preparando** (`preparing`):
  - a revisão mostra o card azul com spinner, "Preparando a assinatura" e "O contrato acabou de ser gerado. A assinatura será liberada em instantes, nesta mesma tela.";
  - o botão fica cinza desabilitado, "Preparando a assinatura…", com spinner (`as-10`);
  - quando a sequência acaba sem mudança, o card vira "Está demorando mais que o normal" com "Quando a assinatura for liberada, você também recebe o link por e-mail." e "Atualizar". Isso é verdade: no envio, o serviço manda o e-mail ao responsável.
- **Indisponível** (`signingUnavailable`, para não confundir com o `ContractDetailStatus.unavailable` da VAN-31, que é o contrato que não abre por 403/404):
  - exibido pela tela exclusiva de bloqueio (D12b), com "Assinatura ainda não liberada", sem "Recusar contrato" e sem consulta automática. Pode durar dias: o contrato só é enviado depois que a flag é ligada para o motorista e a equipe pede o envio (VAN-169). Por isso o texto não fala em minutos nem pede para tentar de novo;
  - "Avisaremos" se cumpre no envio: o serviço manda o e-mail ao responsável, e o motorista recebe push e e-mail na vez dele;
  - se o 409 `disabled` ou `send_failed` acontecer durante a revisão, a revisão fecha (`contractChanged`) para o detalhe exibir a tela exclusiva.
- **Por que o app pergunta ao link** em vez de o back mandar um campo: o desenho do back (D5 de lá) já distingue os dois casos no 409, e o pedido é um só por abertura da tela. *Alternativa rejeitada:* um `signature.enabled` no contrato, que pediria mudança no back para um caso que só existe com a assinatura desligada.

### D6. "Confirmando" e a confirmação que não chega

O back não redireciona de volta ao app, e o responsável não recebe push da própria assinatura. A única forma de saber é ler o contrato.

- **Início:** `ContractDetailCubit.startConfirming()` guarda o status de quando a página abriu (`AWAITING_CLIENT` ou `AWAITING_DRIVER`) e entra em `confirming`. É estado só em memória, no cubit: se o app morre, a tela abre normal.
- **Tela (`as-3`):**
  - card azul com spinner, "Confirmando sua assinatura" e "Leva alguns segundos. Se sair desta tela, a confirmação aparece quando você voltar ao contrato.";
  - em "Assinaturas", a linha de quem lê diz "Confirmando a assinatura";
  - o rodapé tem só "Abrir a assinatura de novo" (secundário), com a nota "Fechou a página antes de assinar? Abra de novo pelo botão abaixo. O link é o mesmo até o fim do prazo.";
  - sem "Recusar contrato".
- **Fim:** o `confirming` acaba assim que o status muda (qualquer mudança) ou quando a sequência própria (D7) acaba. Se acaba sem mudança, a tela vira `confirmMissing` (`as-18`):
  - card âmbar "Ainda não recebemos sua assinatura" e "Se você assinou, ela aparece aqui em alguns minutos. Se fechou a página antes de assinar, abra a assinatura de novo.";
  - a linha de quem lê volta a "Assina até …" com as horas que faltam;
  - rodapé "Abrir a assinatura de novo" (primário) e "Atualizar".
- **Puxar para atualizar** e "Atualizar" recarregam a qualquer momento. Se a assinatura chegou, a tela segue o status novo. "Recusar contrato" volta a aparecer só quando a pessoa sai e entra de novo no contrato, porque quem acabou de tentar assinar não deve recusar no impulso.
- **iOS:** o `SFSafariViewController` abre por cima do app sem tirá-lo do primeiro plano, então a consulta corre enquanto a pessoa assina. Por isso a sequência do "Confirmando" vai a cerca de 5 min (D7), e se a pessoa sair para o app de e-mail e voltar (`resume`) já em `confirmMissing`, o cubit reinicia o `confirming` com uma leitura imediata. No Android, o Custom Tabs põe o app em segundo plano: a consulta pausa e, ao voltar, recomeça do início, porque a volta é o momento que importa.

### D7. Um dono para a consulta automática, com uma sequência por motivo

O `ContractDetailCubit` (D17 da VAN-31) passa a consultar por cinco motivos, nunca dois ao mesmo tempo. Vale o primeiro da lista que se aplica:

| Motivo | Quando | Esperas (contadas da resposta anterior) | Sequência acabou |
|---|---|---|---|
| Documento gerando | documento `PENDING` | 1, 2, 3, 5, 8, 13 s (~32 s), como hoje | "demorando" (VAN-31) |
| Confirmando | `confirming` (D6) | 2, 3, 5, 5, 10, 10, 15, 15, 15, 30, 30, 30, 45, 45, 60 s (~5 min) | `confirmMissing` |
| Preparando | `preparing` (D5) | 1, 2, 3, 5, 8, 13 s (~32 s) | "demorando" do preparando |
| Finalizando | `FINISHING` | 30, 30, 30, 60 s (leituras aos 30 s, 1 min, 1 min 30 s e 2 min 30 s) | `finishingSlow`: para o spinner, mostra ícone de relógio e orienta a puxar a tela para baixo para atualizar (sem botão no card) |
| Prazo vencido | `deadlinePassed` (D8) | 30, 30, 60 s (leituras aos 30 s, 1 min e 2 min) | fica no "prazo terminou", sem mudar o texto; o puxar para atualizar cobre o resto |

- **Igual à VAN-31:** recarrega só o `GET` do contrato, em silêncio; falha de rede conta como tentativa; `pause` cancela a espera; `resume` recarrega uma vez e continua a sequência (o confirmando recomeça do início); `refresh` não reinicia; `close` para tudo.
- **Troca de motivo:** quando o contrato muda de motivo, por exemplo documento `READY` e depois `NOT_SENT`, a sequência nova começa do zero.
- **Esperas injetáveis:** são listas injetáveis por motivo (`ContractPollingSchedules`), para os testes com `fake_async`.
- **Finalizando e prazo vencido esperam pelo back, não pela pessoa:** nos dois, o back termina sozinho em cerca de 1 min (a espera de 1 min depois da última assinatura; a varredura do prazo a cada 1 min, que confere o provedor antes de cancelar). Ler a cada poucos segundos só adiantaria a tela em segundos, então as esperas são longas e poucas. A última leitura passa de 2 min para cobrir uma rodada atrasada ou o relógio do aparelho um pouco adiantado. Se nem assim mudar (por exemplo, a varredura com fila, que trata no máximo 5 contratos por rodada), a tela fica como está e o puxar para atualizar resolve.
- **Custo:** até 12 `GET` do nosso back em 3 min no confirmando, 4 no finalizando e 3 no prazo vencido, sempre um motivo por vez, só com a tela aberta e em primeiro plano. Nenhuma chamada ao serviço de assinatura. Aceito.

### D8. Prazo: data e hora locais e horas que faltam

- **Formatadores** (`core/formatters/deadline_formatter.dart`):
  - `formatDayAndTime(l10n, instant)` → "05/12 às 15:10", no fuso do aparelho;
  - `formatHoursLeft(l10n, now, deadline)` → "47 h", com as horas inteiras arredondadas para baixo, "< 1 h" abaixo de uma hora e `null` depois do prazo.
- **Fonte do "agora":** um `Clock` injetável, para os testes. Não há timer: o número é recalculado a cada `emit` (consulta, volta ao app, puxar para atualizar).
- **Prazo vencido sem o back ter cancelado ainda** (a varredura do back roda a cada minuto e confere o provedor antes):
  - a linha da vez diz "O prazo para assinar terminou." e esconde "Revisar e assinar" e "Recusar contrato";
  - o cubit consulta o contrato pela sequência do prazo vencido (D7: 30, 30 e 60 s);
  - a tela vira o cancelado quando uma leitura trouxer o `CANCELLED`.

  O app não assina fora do prazo, mesmo que o serviço ainda aceitasse.
- **Fuso:** o push do back usa o horário de São Paulo, e o app usa o fuso local do aparelho (melhor experiência para o usuário em qualquer fuso do Brasil, inclusive UTC-4/UTC-5); diferença de fuso com o push é aceita.
- **Chip das horas:** `VanepExpiryChip`, urgente (âmbar) abaixo de 12 h.

### D9. O detalhe por estado da assinatura

O mapeador ganha um `ContractSignatureView`, derivado do contrato, do viewer e do estado do cubit:

- `none`: sem `signature`, como a VAN-31;
- `preparing`, `preparingSlow` e `signingUnavailable`;
- `yourTurn` e `waitingOther`;
- `confirming` e `confirmMissing`;
- `finishing`, `finishingSlow` e `signed`;
- `deadlinePassed`;
- `cancelled` (D12).

Com o documento fora de `ready`, vale o que a VAN-31 já mostra. Com `signature: null`, o detalhe fica como hoje.

**Responsável:**

| View | Card do topo | Rodapé |
|---|---|---|
| `yourTurn` | "Aguardando sua assinatura" · "Assine até {prazo}. Em seguida, o motorista assina." · chip "{h} h" | "Revisar e assinar" + "Recusar contrato" |
| `preparing`, `preparingSlow` | "Aguardando sua assinatura" · "Em seguida, o motorista assina." (sem prazo) | "Revisar e assinar" (a revisão mostra o preparando) + "Recusar contrato" |
| `signingUnavailable` | o mesmo, sem prazo | "Revisar e assinar" (a revisão mostra o indisponível), sem "Recusar contrato" |
| `confirming`, `confirmMissing` | D6 | D6 |
| `waitingOther` | "Aguardando o motorista" · "{primeiro nome do motorista} tem até {prazo} para assinar." · chip | nenhum; nota "Se o prazo passar sem a assinatura do motorista, o contrato é cancelado e você pode pedir um novo orçamento." (`as-4`) |
| `finishing` | "Assinaturas concluídas" · "Estamos finalizando o contrato. Isso costuma levar cerca de um minuto." | "Falar com o motorista"; nota "Você não precisa fazer nada. Avisamos por aqui e por e-mail quando o contrato estiver assinado." (`as-9`) |
| `finishingSlow` | "Assinaturas concluídas" · "A finalização está levando mais tempo que o normal. Puxe a tela para baixo para atualizar." (ícone de relógio, sem spinner e sem botão no card) | mesmo rodapé e nota do `finishing` |
| `signed` | tela própria (D12c) | tela própria (D12c) |
| `deadlinePassed` | "O prazo para assinar terminou." · "O contrato vai ser cancelado em instantes." | nenhum |

**Motorista:**

| View | Card do topo | Rodapé |
|---|---|---|
| `waitingOther` | "Aguardando {primeiro nome do responsável}" · "{nome} tem até {prazo} para assinar. Depois é a sua vez." (em `NOT_SENT`: "{nome} assina primeiro. Depois é a sua vez.") | "Recusar contrato", com a nota "Não tem mais vaga? Recuse agora: {nome} recebe o aviso e não assina à toa." (`moto-as-1`) |
| `yourTurn` | "Sua vez de assinar" · "Assine até {prazo} para confirmar a vaga de {alunos}." · chip | "Revisar e assinar" + "Recusar contrato" (`moto-as-2`) |
| `signingUnavailable` | card âmbar (D5) | nenhum |
| `confirming`, `confirmMissing` | como o responsável (D6) | D6 |
| `finishing` | como o responsável | nenhum; nota "{alunos} entra(m) na sua rota quando o contrato for finalizado. Avisamos por aqui e por e-mail." (`moto-as-6`) |
| `finishingSlow` | como o responsável | mesmo rodapé e nota do `finishing` |
| `signed` | tela própria (D12c) | tela própria (D12c) |
| `deadlinePassed` | como o responsável | nenhum |

**Seção "Assinaturas":** com `signature`, ela fica no lugar de "Partes" (R06a: o nome das partes aparece uma vez só). Uma linha por parte, na ordem da assinatura, com avatar de iniciais:

- **Assinou:** check verde, "Você assinou" ou "{nome completo} assinou", e "{dd/MM} às {HH:mm}".
- **Na vez:** relógio âmbar, "Assina até {prazo}".
- **Esperando:** cinza, "Assina depois de você" ou "Assina depois de {primeiro nome}".
- **Confirmando:** ampulheta, "Confirmando a assinatura".

Sem `signature`, "Partes" fica como hoje.

**Nomes das partes** (uma regra para o detalhe, a folha de recusa e o cancelado):

- **Dentro de uma frase** (card do topo, notas, card do motivo e card azul do cancelado, "{nome} recusou", "{nome} não assinou no prazo", "Assina depois de {nome}"): o primeiro nome, pelo `firstNameOf` que já existe (`core/formatters/names_formatter.dart`). "João Pedro Lima" vira "João". O app não tenta adivinhar nome composto.
- **Onde a pessoa é identificada** (as linhas de "Assinaturas", o "Resumo do contrato" e o subtítulo da folha de recusa): o nome completo, como o back manda ("João Pedro Lima assinou", "Maria Oliveira · Responsável").

O canvas usa "João Pedro" nas frases porque o motorista de exemplo tem nome composto; vale a regra acima.

**Linhas e notas:**

- "Cláusulas em destaque" continua.
- A nota "Alterações de escola, endereço ou dias exigem aditivo aceito pelas duas partes." continua em `yourTurn` e `signed`.
- A linha do PDF segue o D10.

### D10. O PDF assinado

- **Com `signedPdfSha256`:** a linha do PDF vira "Contrato assinado (PDF)", sem subtítulo. Ela abre o visualizador da VAN-31 com `DownloadSignedContractDocument(token, version: signedPdfSha256)`, e o compartilhar e o baixar valem igual.
- **Em `finishing`:** a linha continua "Contrato em PDF" (o original), com "Ainda sem as assinaturas."
- **`SIGNED` sem `signedPdfSha256`** (contrato assinado pelo admin antes da assinatura ligada): a linha do original, como hoje.
- **No cancelado:** o back devolve `signedPdfSha256: null` para todo contrato `CANCELLED`, então a tela de cancelado não tem linha do PDF.
- **O `ContractDocumentCubit`** ganha a origem (`original` ou `signed`), para o visualizador não ter duas implementações. O `ContractDocumentExit.notReady` também cobre o 409 `not_signed`.

### D11. Recusa

- **Entrada:** "Recusar contrato", no detalhe, só quando `canViewerRefuse` (D2), o documento é `ready` e a tela não está em `signingUnavailable`, `confirming`, `confirmMissing` nem `deadlinePassed`.
- **Folha** (`VanepSheet`, `as-5` e `moto-as-3`):
  - título "Recusar contrato" e subtítulo "O contrato é cancelado, e {nome completo da outra parte} recebe o aviso com o motivo." (D9, nomes). Quando o motivo escolhido é "Outro", o subtítulo muda para "O contrato é cancelado e {nome completo da outra parte} recebe o aviso. O relato fica restrito à equipe Vanep." O canvas usa "é avisado/avisada"; o app não sabe o gênero, então o texto evita;
  - os motivos do papel (D16), um rádio por linha. "Outro" abre o campo "Conte o motivo", obrigatório, com contador e no máximo 280 caracteres (o back conta igual);
  - botões "Recusar contrato" (destrutivo, só com um motivo escolhido e, em "Outro", texto não vazio) e "Voltar".
- **Confirmação:** a própria folha é a confirmação. Não há segundo diálogo.
- **`ContractRefusal`:** o domínio corta os espaços do texto e manda `note` só com `OTHER`, para o back não receber um texto que ele ignoraria.
- **`ContractRefusalCubit`:** é dono da escolha, do envio e do erro. O botão mostra spinner enquanto envia, e a folha não fecha por arrasto durante o envio. As respostas seguem o D3.
- **O texto do "Outro" é só da Vanep:** o app nunca o mostra depois de enviado. O back não o devolve às partes.

### D12. Contrato cancelado: um layout para todos os motivos

Decisão do dono (04/12/2026): o layout da `resp-estudo-as-14` vale para todo contrato `CANCELLED` com `signature`, nos dois lados. O que muda por caso é o texto e as ações, e o mapeador decide tudo (`ContractCancelledView`):

- **Cabeçalho:** sem "Contrato", com o X para fechar.
- **Cabeçalho de resultado:** círculo vermelho com `block` e "Contrato cancelado", sem subtítulo.
- **Card do motivo** (decisão do dono, 06/12/2026): a informação principal da tela, no lugar do antigo card "Este contrato não tem validade". Fundo vermelho claro, com:
  1. quem cancelou: um sinal à esquerda e o título do caso (tabela abaixo);
  2. a caixinha do motivo, fundo branco e sem rótulo, só nos casos que têm um;
  3. uma linha separada com `gpp_bad`: "Este contrato não vale para nenhuma das partes." No caso "cancelado depois de assinado", "Este contrato não vale mais para nenhuma das partes.".

  | Caso | Sinal | Título | Caixinha |
  |---|---|---|---|
  | A outra parte recusou | avatar com as iniciais do nome completo da outra parte | "{primeiro nome} recusou o contrato"; para o responsável, "Seu motorista" embaixo | o motivo como quem recusou escolheu na folha (D16, "Recusa, motivos"); em `OTHER`, sem caixinha |
  | Você recusou | avatar com as iniciais do seu nome completo, como o da outra parte | "Você recusou o contrato" | o seu motivo, como na folha; em `OTHER`, sem caixinha |
  | O seu prazo terminou | `timer_off` | "Você não assinou no prazo" | nenhuma |
  | O prazo da outra parte terminou | `timer_off` | "{primeiro nome} não assinou no prazo" | nenhuma |
  | Vaga já preenchida | `event_seat` | "A vaga de {alunos} já foi preenchida" (plural: "As vagas de {alunos} já foram preenchidas") | "{alunos} já tem outro contrato assinado para os mesmos dias e trechos." |
  | Equipe Vanep, antes ou depois de assinado | quadrado da marca com "V" | "A equipe Vanep cancelou o contrato" | nenhuma |
  | `cancelReason` desconhecido | `block` | "Este contrato foi cancelado" | nenhuma |

  O texto do "Outro" nunca aparece: o back só manda o `refusalNote` ao admin, e só a Vanep lê (D11). O card não tem data: o back não manda quando a recusa ou o cancelamento aconteceu, e o `deadlineAt` não vem fora da vez de assinar.
- **"Assinaturas"** como linha do tempo, nesta ordem:
  1. "Aceite da proposta", com `createdAt`;
  2. a linha do responsável;
  3. a linha do motorista;
  4. só no `SLOT_TAKEN` e no `ADMIN_CANCELLED`, uma linha final vermelha em negrito: "Cancelado: vaga já preenchida" ou "Cancelado pela equipe Vanep".

  Cada linha de parte é uma de quatro, com os textos do D16:

  | Estado da parte | Bolinha | Texto de quem lê | Texto da outra parte |
  |---|---|---|---|
  | assinou | verde, check | "Sua assinatura" + "{dd/MM} às {HH:mm}" | "Assinatura do motorista" / "Assinatura do responsável" + horário |
  | recusou | vermelha, X | "Você recusou" | "{primeiro nome} recusou" |
  | não assinou no prazo | vermelha, X | "Você não assinou no prazo" | "{primeiro nome} não assinou no prazo" |
  | não chegou a vez | cinza, traço | "Sua assinatura", sem horário | "Assinatura do motorista" / "Assinatura do responsável", sem horário |

  O motivo fica só no card do motivo; a linha do tempo não repete. Nenhuma linha tem data de cancelamento.
- **"Resumo do contrato":**
  - para o responsável: o nome completo do motorista e a van;
  - para o motorista: o nome completo do responsável com "Responsável";
  - depois, as linhas Valor, Aluno e Período. Sem selo "Cancelado", que repetia o título.
- **Linha do PDF:** nenhum caso do cancelado exibe linha do PDF (o back devolve `signedPdfSha256: null` para todo `CANCELLED`).
- **Card azul:** o próximo passo do caso.
- **Rodapé:** dois botões no máximo.

| Caso | Card azul | Ações do responsável | Ações do motorista |
|---|---|---|---|
| A outra parte recusou | resp.: "{alunos} está livre para outro motorista. Busque de novo e peça um orçamento." · mot.: "A vaga de {alunos} na sua van continua livre." | "Buscar outro motorista", "Falar com a equipe Vanep" | "Ver negociações", "Falar com a equipe Vanep" |
| Você recusou | resp.: "{motorista} recebeu o aviso. Se mudar de ideia, peça um novo orçamento: ele monta uma nova proposta." · mot.: "{responsável} recebeu o aviso com o motivo e pode procurar outro motorista." (em `OTHER`, sem "com o motivo": "{responsável} recebeu o aviso e pode procurar outro motorista.") | "Buscar outro motorista", "Pedir novo orçamento" | "Ver negociações", "Falar com a equipe Vanep" |
| O seu prazo terminou | resp.: "Ainda quer o transporte com {motorista}? Peça um novo orçamento: ele monta uma nova proposta, e o contrato sai de novo depois do aceite." · mot.: "{responsável} também recebeu o aviso. Se ainda quiser o transporte, pede um novo orçamento e você manda uma nova proposta." | "Pedir novo orçamento", "Buscar outros motoristas" | "Ver negociações", "Falar com a equipe Vanep" |
| O prazo da outra parte terminou | resp.: "{alunos} está livre para outro motorista. Se ainda quiser {motorista}, peça um novo orçamento." · mot.: "A vaga de {alunos} na sua van continua livre. Se {responsável} ainda quiser o transporte, pede um novo orçamento." | "Buscar outro motorista", "Pedir novo orçamento" | "Ver negociações", "Falar com a equipe Vanep" |
| Vaga já preenchida (`SLOT_TAKEN`) | resp.: "O outro contrato de {alunos} foi concluído antes deste e é o que vale. Ele aparece na aba Vans." · mot.: "Outro contrato de {alunos} foi concluído antes deste. A vaga na sua van continua livre." | "Ver minhas vans", "Falar com a equipe Vanep" | "Ver negociações", "Falar com a equipe Vanep" |
| Equipe Vanep (`ADMIN_CANCELLED`) | resp.: "Tem dúvida sobre o cancelamento? A equipe Vanep explica o motivo e ajuda a encontrar outro motorista." · mot.: "Tem dúvida sobre o cancelamento? A equipe Vanep explica o motivo. A vaga de {alunos} na sua van continua livre." | "Buscar outro motorista", "Falar com a equipe Vanep" | "Ver negociações", "Falar com a equipe Vanep" |
| Equipe Vanep depois de assinado (`wasCancelledAfterSigning`, D2) | o mesmo da linha acima | o mesmo da linha acima | o mesmo da linha acima |

- **Quem recusou:** sai de `cancelReason` e do viewer: `CLIENT_REFUSED` lido pelo responsável é "você recusou"; lido pelo motorista, é "a outra parte recusou".
- **Prazo:** quem perdeu o prazo sai do `missedDeadlineParty` (D2).
- **Cancelado depois de assinado:** sai do `wasCancelledAfterSigning` (D2). É o contrato que já valia (`SIGNED` ou adiante) e a equipe Vanep cancelou. Usa o mesmo layout, com o card do motivo da equipe Vanep e "não vale mais", as duas assinaturas com horário e a linha final "Cancelado pela equipe Vanep". Canvas: `resp-estudo-as-19`.
- **Nomes:** seguem a regra do D9 (primeiro nome nas frases, nome completo no resumo), sem artigo ("Maria recusou", "Pedro já tem…"), porque o app não sabe o gênero. Pelo mesmo motivo, o aviso é "recebeu o aviso", e não "foi avisado".
- **`cancelReason` desconhecido ou nulo**, num `CANCELLED` com `signature`: o card do motivo "Este contrato foi cancelado", sem linha final, com as ações da equipe Vanep.
- **Contrato do admin sem `signature`:** o detalhe de hoje, com a linha "Cancelado".

### D12b. Telas exclusivas de falha e bloqueio no envio

Decisão do dono (05/12/2026): os estados de bloqueio/falha antes da assinatura ganham uma tela exclusiva irmã do cancelado (`ContractBlockedView` + `ContractBlockedBody` + `ContractBlockedFooter`), focada no problema, sem card de resumo duplicado, sem card de prazo, sem subtítulos nos passos pendentes/atalhos e sem citar provedor externo:

| Caso | Gatilho | Banner | Timeline | Ações do rodapé | Recusar |
|---|---|---|---|---|---|
| `yourEmailInvalid` | `SEND_FAILED` + `INVALID_CLIENT_EMAIL` (resp.), `INVALID_DRIVER_EMAIL` (mot.) ou `INVALID_SIGNER_EMAIL` (ambos) | Âmbar: "Atualize seu e-mail no cadastro" (mensagem genérica sem citar o e-mail atual da sessão, pois o usuário pode já tê-lo alterado) | Aceite da proposta → Atualizar e-mail em Dados pessoais → Falar com o suporte Vanep → Assinatura do contrato | **Ver dados pessoais** + **Suporte Vanep** | Sim |
| `otherPartyPending` | `SEND_FAILED` + e-mail inválido da outra parte (tela idêntica para os dois lados, sem expor a outra parte) | Azul: "Aguarde a liberação da assinatura" | Aceite da proposta → Ajuste cadastral da outra parte → Assinatura do contrato | **Atualizar status** + **Suporte Vanep** | Sim |
| `sendFailedTechnical` | `SEND_FAILED` + `sendFailureCode` nulo/`unknown` | Azul: "A equipe Vanep já foi avisada" | Aceite da proposta → Liberação da assinatura → Sua assinatura / outra parte | **Atualizar status** + **Suporte Vanep** | Sim |
| `documentFailed` | `AWAITING_SIGNATURES` + documento `FAILED`/`unknown` | Âmbar: "A equipe Vanep já está resolvendo" | Aceite da proposta → Preparação do contrato → Assinatura do contrato | **Atualizar status** + **Suporte Vanep** | Não |
| `signingUnavailable` | `NOT_SENT` + 409 `disabled` | Azul: "Você não precisa fazer nada agora" | Aceite da proposta → Contrato preparado → Aguardando liberação da assinatura | **Atualizar status** + **Suporte Vanep** | Não |

Todas as 5 telas têm cabeçalho sobre `surface` (`CloseButton` + botão `refresh`), `VanepOutcomeHeader(tone: VanepOutcomeTone.warning)` e `VanepMenuCard` com a linha única **"Ver contrato"** (abre o `ContractDetailBody` em modo consulta). **Ver dados pessoais** existe apenas em `yourEmailInvalid`.

### D12c. Contrato assinado em tela própria

Decisão do dono (05/12/2026): o contrato `SIGNED` deixa o detalhe e ganha uma tela própria, irmã do cancelado e das telas de bloqueio. Canvas: `resp-estudo-as-6b` e `moto-estudo-as-4b` ("Contrato assinado (tela própria)"). Ela aparece onde o detalhe mostrava o card verde, isto é, com `ContractSignatureView.signed`: assinatura `SIGNED` e contrato `SIGNED`. `ACTIVE` e os status seguintes continuam no detalhe com a linha de situação da VAN-31.

- **Cabeçalho:** sobre `surface`, só o `CloseButton`. O X fecha o contrato e volta para onde a pessoa o abriu.
- **Topo:** `VanepOutcomeHeader(tone: success)` com `task_alt` e "Contrato assinado!", sem subtítulo.
- **Início do transporte:** card com o mês abreviado sobre o dia ("FEV" / "1") e "Início do transporte" · "{dia da semana}, {dia} de {mês}" ("Segunda, 1º de fevereiro").
- **A outra parte:** o responsável vê "Seu motorista", com o nome e "{modelo} · {placa}" do resumo; o motorista vê "Responsável", com o nome e "Responsável por {alunos}". O app não sabe o gênero, então o texto evita "pelo/pela".
- **"Assinaturas":** linha do tempo só com etapas concluídas: "Aceite da proposta", depois cada parte na ordem da assinatura ("Você assinou" ou "{nome completo} assinou"), com "{dd/MM} às {HH:mm}". Um contrato assinado antes da assinatura eletrônica, sem os horários, fica só com o aceite.
- **"Contrato":** a linha do PDF (D10: "Contrato assinado (PDF)" com o arquivo assinado, ou "Contrato completo em PDF" com o original) e, no mesmo card, "Valor", "Aluno(s)" e "Período", no formato do cancelado.
- **Rodapé:** "Falar com o motorista" (responsável) ou "Ver alunos da van" (motorista), e o link "Ver contrato completo", que abre o contrato em modo consulta (o mesmo do D12b).
- **Sai do detalhe:** o card verde, "Ver alunos da van" no rodapé da assinatura e a nota de aditivo no assinado.

### D13. Ações e entradas, montadas no `app.dart`

O `contracts` não importa outros módulos (R02). Cada ação chega por callback em `ContractDetailActions`, e cada callback é montado no `app.dart`:

| Ação | Destino |
|---|---|
| "Revisar e assinar" | a revisão (os dois lados), com o `ContractSigningCubit` e o `ContractDetailCubit` do detalhe (`BlocProvider.value`) |
| "Assinar" (revisão) e "Abrir a assinatura de novo" | `ContractSigningCubit.requestSignature()` |
| "Recusar contrato" | a folha (D11) |
| "Buscar outro motorista" / "Buscar outros motoristas" | `openDriverSearch` |
| "Pedir novo orçamento" | `openQuoteRequest(context, contract.driverToken)` |
| "Ver minhas vans" | a aba Vans do responsável |
| "Ver negociações" | a aba Propostas do motorista |
| "Falar com o motorista" | `ListMyConversations`, a conversa com o `driverToken` do contrato e `openConversationChat`. Sem conversa: aviso "Não encontramos a conversa com o motorista." |
| "Ver alunos da van" | as vans do motorista, a do `vehicleToken` e `openDriverVanStudents`. Sem a van: `openDriverVans` |
| "Ver contrato completo" (D12c) | o contrato em modo consulta, com o `ContractDetailCubit` da tela (`BlocProvider.value`) |
| "Falar com a equipe Vanep" | `VanepComingSoonPage` (decisão do dono) |

"Proposta aceita" recebe, além do `AcceptedDocumentStep`, o `signatureHoursLeft` (`String?`), calculado no `app.dart` pelo mesmo formatador (D8). A etapa "Sua assinatura" mostra "Faltam {n} h" quando ele vem preenchido, e o `client_proposals` continua sem importar o `contracts`.

"Ver contrato", na "Proposta aceita", troca a página pelo detalhe do contrato (`pushReplacement`), como o aceite já troca o detalhe da proposta por ela. Voltar do contrato leva para onde a família começou (Início, Propostas ou o chat), nunca de novo para a "Proposta aceita". A rota do contrato é montada com o contexto do `Navigator`, que dura mais que a página trocada.

### D14. Pushes

- **Tocar:** `CONTRACT_AWAITING_DRIVER_SIGNATURE`, `CONTRACT_SIGNED` e `CONTRACT_CANCELLED` aparecem como qualquer push, pelo sistema ou pela `LocalNotificationDisplay`. Tocar só abre o app (VAN-100). Uma fase leva o teste que garante que os três tipos não caem no alvo `contract`.
- **Com o detalhe aberto:** o push em primeiro plano não recarrega o contrato. A consulta automática (D7) e o puxar para atualizar cobrem isso, e ligar push a tela é da VAN-100.

### D15. Branches e fases

- **Issue no Genwork:** VAN-32, a mesma do back (decisão do dono na VAN-31: o mobile vai na mesma task).
- **Branches:** empilhadas em fila, com a spec em `feat/VAN-32-spec-contract-signature` a partir da `main`. Cada fase é `feat/VAN-32-m<n>-<nome>`, nasce da anterior, e o PR dela aponta a anterior como base. A pilha entra na `main` de uma vez, junto com a do back. Plano no `tasks.md`.
- **R20:** o contrato do repositório (fase 1) vem antes da implementação (fase 2).
- **R23:** as fases 4 e 6 são as que mais podem passar das 600 linhas. Acima disso, a fase é dividida antes de implementar.

### D16. Textos (pt / en)

| Onde | pt | en |
|---|---|---|
| Revisão, linha do serviço | "Abrimos um serviço seguro de assinatura eletrônica. Lá, confirme seus dados, assine e feche a página para voltar ao app." | "We open a secure e-signature service. There, confirm your details, sign, and close the page to return to the app." |
| Revisão, botão | "Assinar" | "Sign" |
| Preparando | "Preparando a assinatura" · "O contrato acabou de ser gerado. A assinatura será liberada em instantes, nesta mesma tela." · botão "Preparando a assinatura…" | "Preparing the signature" · "The contract was just generated. Signing will be available in a moment, on this same screen." · "Preparing the signature…" |
| Preparando, demorando | "Está demorando mais que o normal" · "Quando a assinatura for liberada, você também recebe o link por e-mail." · "Atualizar" | "This is taking longer than usual" · "When signing is available, you'll also get the link by e-mail." · "Refresh" |
| Indisponível (resp. / mot.) | "Assinatura ainda não liberada" · "Você não precisa fazer nada agora" · "Avisaremos quando o contrato estiver pronto para assinar." | "Signing not available yet" · "You don't need to do anything now" · "We will let you know when the contract is ready to sign." |
| Sem conexão | "Sem conexão. Confira a internet e toque em Assinar de novo." · "Tentar de novo" | "No connection. Check your internet and tap Sign again." · "Retry" |
| Não abriu | "Não deu para abrir a assinatura. Tente de novo." | "We couldn't open the signing page. Try again." |
| Já assinou (link) | "Você já assinou este contrato. Estamos finalizando; a tela se atualiza sozinha." | "You've already signed this contract. We're finishing it; the screen updates by itself." |
| Confirmando | "Confirmando sua assinatura" · "Leva alguns segundos. Se sair desta tela, a confirmação aparece quando você voltar ao contrato." | "Confirming your signature" · "It takes a few seconds. If you leave this screen, the confirmation shows when you come back to the contract." |
| Confirmação pendente | "Ainda não recebemos sua assinatura" · "Se você assinou, ela aparece aqui em alguns minutos. Se fechou a página antes de assinar, abra a assinatura de novo." | "We haven't received your signature yet" · "If you signed, it will show here in a few minutes. If you closed the page before signing, open it again." |
| Reabrir | "Abrir a assinatura de novo" · nota "Fechou a página antes de assinar? Abra de novo pelo botão abaixo. O link é o mesmo até o fim do prazo." | "Open the signing page again" · "Closed the page before signing? Open it again below. The link stays the same until the deadline." |
| Prazo | "Assine até {dia} às {hora}" · "{h} h" · "< 1 h" · "Faltam {h} h" | "Sign by {day} at {time}" · "{h} h" · "< 1 h" · "{h} h left" |
| Prazo vencido | "O prazo para assinar terminou." · "O contrato vai ser cancelado em instantes." | "The signing deadline has passed." · "The contract will be cancelled shortly." |
| Finalizando | "Assinaturas concluídas" · "Estamos finalizando o contrato. Isso costuma levar cerca de um minuto." · demorando: "A finalização está levando mais tempo que o normal. Puxe a tela para baixo para atualizar." | "Signatures complete" · "We're finishing the contract. It usually takes about a minute." · slow: "Finalization is taking longer than usual. Pull down to refresh." |
| Assinado | "Contrato assinado!" · "Início do transporte" · "Seu motorista" · "Responsável por {alunos}" · "Contrato assinado (PDF)" · "Ver contrato completo" | "Contract signed!" · "Transport starts" · "Your driver" · "Guardian of {students}" · "Signed contract (PDF)" · "See the full contract" |
| Recusa, motivos do responsável | "Encontrei outro transporte", "Não preciso mais do transporte", "Discordo de algum termo do contrato", "Há dados errados no contrato", "Outro" | "I found another transport", "I no longer need the transport", "I disagree with a term of the contract", "The contract has wrong data", "Other" |
| Recusa, motivos do motorista | "Não tenho mais vaga", "Não consigo atender o trajeto ou os horários", "Há dados errados no contrato", "Outro" | "I have no seats left", "I can't serve the route or the times", "The contract has wrong data", "Other" |
| Cancelado, linha do tempo | "Aceite da proposta" · "Sua assinatura" · "Assinatura do motorista" · "Assinatura do responsável" · "Você recusou" · "{nome} recusou" · "Você não assinou no prazo" · "{nome} não assinou no prazo" · "Cancelado: vaga já preenchida" · "Cancelado pela equipe Vanep" | "Proposal accepted" · "Your signature" · "Driver's signature" · "Guardian's signature" · "You refused" · "{name} refused" · "You didn't sign in time" · "{name} didn't sign in time" · "Cancelled: seat already taken" · "Cancelled by the Vanep team" |
| Cancelado, card do motivo | "{nome} recusou o contrato" · "Você recusou o contrato" · "Seu motorista" · "Você não assinou no prazo" · "{nome} não assinou no prazo" · "A vaga de {alunos} já foi preenchida" / "As vagas de {alunos} já foram preenchidas" · "A equipe Vanep cancelou o contrato" · "Este contrato foi cancelado" · "Este contrato não vale para nenhuma das partes." · "Este contrato não vale mais para nenhuma das partes." | "{name} refused the contract" · "You refused the contract" · "Your driver" · "You didn't sign in time" · "{name} didn't sign in time" · "The seat for {students} has already been taken" / "The seats for {students} have already been taken" · "The Vanep team cancelled the contract" · "This contract was cancelled" · "This contract isn't valid for either party." · "This contract is no longer valid for either party." |
| Recusa, erros | "Não conseguimos registrar a recusa agora. Nada mudou no contrato. Tente de novo em instantes." · "Tentar de novo" · "Você já assinou este contrato, então ele não pode mais ser recusado." | "We couldn't record the refusal right now. Nothing changed in the contract. Try again in a moment." · "Try again" · "You've already signed this contract, so it can no longer be refused." |

Os textos de cada caso do cancelado estão no D12; os do card do topo e das notas, no D9. Todos vão para o ARB com a versão em inglês na mesma fase em que entram.

## Risks / Trade-offs

- **Pilha do back sem QA no sandbox.** Os testes de DTO usam JSON copiado do back local (`VAN-32/7`), e o QA no aparelho roda contra o sandbox da Autentique. Um ajuste de contrato no back vira um ajuste num DTO.
- **"Confirmando" sem sinal de volta** (D6). No iOS, quem leva mais de 3 min para assinar volta e vê "Ainda não recebemos sua assinatura", que tem "Atualizar" e explica o caso. Aceito. O caminho certo seria o back avisar o app, mas não há push da própria assinatura (decisão do back, D11 de lá).
- **Envio que falha para sempre** (a fila do back desiste): o contrato fica `NOT_SENT`, e o app mostra o preparando "demorando". Só o admin reenvia, pelo painel (VAN-125). Aceito; não há o que o app possa fazer.
- **Relógio do aparelho errado** muda as horas que faltam e o "prazo vencido" local. Quem cancela é o back, e o app só esconde os botões. Aceito.
- **Listas de propostas dizem "Aceita"** para uma proposta cujo contrato foi cancelado: o back mantém a proposta `ACCEPTED` (S21). O detalhe do contrato mostra o cancelado. O selo nas listas é da fase 5 do back.
- **"Falar com o motorista" pede a lista de conversas** a cada toque. É uma lista pequena; um `conversationToken` no contrato evitaria a chamada, mas pede mudança no back para pouco ganho.

## Open Questions

Nenhuma. As decisões do dono de 04/12/2026 estão no D12 (um layout de cancelado, sem datas) e no D13 ("Falar com a equipe Vanep" → "Em breve"). As pranchetas que faltavam estão no canvas (versão `1796426371-77c9`): `resp-estudo-as-15` a `-19` e `moto-estudo-as-11` e `-12`. O card do motivo do cancelado (D12, 06/12/2026) está no canvas na versão `1796528412-2149`.

Decisões do dono de 04/12/2026, na revisão da spec contra o back e o canvas:

- a revisão fecha sozinha e devolve um `ContractReviewExit` ao detalhe (D3, D4);
- o contrato assinado e depois cancelado pela equipe Vanep usa o layout do cancelado com o card da equipe Vanep ("não vale mais") e o PDF assinado (D2, D10, D12, `resp-estudo-as-19`);
- nomes: primeiro nome nas frases, nome completo onde a pessoa é identificada (D9);
- cancelado: o card do motivo diz quem cancelou e por quê, e a linha do tempo só mostra o que aconteceu, sem o motivo (D12, decisão de 06/12/2026);
- o pedido do link antes do envio trata todas as respostas (D5);
- o estado da assinatura desligada se chama `signingUnavailable` (D5);
- o prazo vencido consulta o contrato por 30, 30 e 60 s, e o finalizando por 30, 30, 30 e 60 s, poucas leituras porque nos dois casos o back termina sozinho em cerca de 1 min (D7, D8).
