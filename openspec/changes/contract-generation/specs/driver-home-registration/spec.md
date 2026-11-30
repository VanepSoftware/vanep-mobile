## Purpose

Leva o motorista do cadastro incompleto até "Em análise" pela Início: o card de cadastro nas 4 etapas do estudo, cada uma com a conclusão que o back informa e o destino dela, o envio para análise e a entrada de Documentos (M0). Canvas: Motorista · Estudo 8c e M0 · Documentos (atalho do Início).

## ADDED Requirements

### Requirement: Quatro etapas de cadastro

O `DriverIncompleteCard` SHALL listar, em ordem: "Seus dados", "Sua van", "Documentos" e "Áreas de atendimento", com a sobrelinha "Cadastro · N de 4", a barra de progresso e o título "Complete seu cadastro". O card SHALL NOT ter rodapé ("Depois do envio, a análise leva até 2 dias úteis." saiu).

A conclusão SHALL vir do `GET /api/drivers/me/onboarding` (`profileStep`, `vehicleStep`, `cnhStep`, `documentsStep`) e, para as áreas, de `GET /api/drivers/me/service-areas` com pelo menos uma área (o back não tem essa etapa):

- Seus dados: `profileStep.completed` (preço base e cidade, que é o endereço ou uma área);
- Sua van: `vehicleStep.completed` (pelo menos uma van);
- Documentos: `cnhStep.completed` e `documentsStep.completed` (enviado = aprovado ou em análise com arquivo; uma van completa basta);
- Áreas de atendimento: pelo menos uma área. Uma falha ao ler as áreas deixa a etapa pendente.

As bolinhas das etapas SHALL ser ligadas por um traço, aceso no trecho que sai de uma etapa concluída. Uma etapa concluída SHALL mostrar o check. A primeira não concluída SHALL ser a atual, marcada por um halo na bolinha (sem a palavra "Agora"; o leitor de tela diz "<etapa>, etapa atual") e com uma linha de apoio:

- Seus dados: "Falta seu endereço", ou "Falta seu preço base";
- Sua van: "Cadastre a van que você vai usar";
- Documentos: "CNH reprovada, envie de novo", "CNH vencida, envie a nova" ou "A categoria da CNH não serve para transporte escolar", conforme o `cnhStep`; senão "CNH, seus documentos e os da van · N pendentes" (a CNH, os pessoais que faltam e os da van mais perto de completa) ou, sem contagem, "CNH, seus documentos e os da van";
- Áreas de atendimento: "Bairros e escolas que você atende".

#### Scenario: Quatro etapas em ordem

- **WHEN** um motorista com cadastro incompleto abre a Início
- **THEN** o card lista as quatro etapas em ordem, sem o rodapé, e nenhum dos seis rótulos antigos

#### Scenario: Etapa atual

- **WHEN** Seus dados e Sua van estão concluídas e faltam dois documentos
- **THEN** as duas primeiras têm check, Documentos tem o halo e "CNH, seus documentos e os da van · 2 pendentes", e a sobrelinha diz "Cadastro · 2 de 4"

#### Scenario: CNH reprovada

- **WHEN** o `cnhStep` traz `cnh_rejected` e Documentos é a etapa atual
- **THEN** a linha de apoio diz "CNH reprovada, envie de novo"

### Requirement: Cada etapa abre o seu destino

Toda linha do card SHALL ser tocável, concluída ou não, e "Continuar" SHALL abrir a etapa atual:

- Seus dados → o formulário de endereço quando falta o endereço; senão Dados pessoais;
- Sua van → Cadastro de van sem van; senão Minhas vans;
- Documentos → a M0;
- Áreas de atendimento → Áreas de atendimento.

Ao voltar de qualquer destino, a Início SHALL recarregar.

#### Scenario: Continuar abre a etapa atual

- **WHEN** Seus dados está concluída e o motorista toca "Continuar" sem van
- **THEN** abre o Cadastro de van e, ao voltar, a Início recarrega

### Requirement: Envio para análise

Com as quatro etapas concluídas, o botão do card SHALL virar "Enviar para análise" e chamar `POST /api/drivers/me/submit-onboarding`. O app SHALL exigir as áreas antes do envio, embora o back não exija. Ao enviar, a Início recarrega e mostra "Em análise". Se o back recusar (400 ou 422 com `detail`), o aviso da Início SHALL mostrar o `detail`; outra falha SHALL mostrar "Não foi possível enviar seu cadastro. Tente de novo.". O cubit SHALL conferir as etapas com dados recarregados e não enviar com uma etapa pendente ("Ainda falta concluir uma etapa do cadastro.").

O card "Em análise" SHALL mostrar "Enviado em dd/mm" a partir do `submittedAt`, quando vier.

Os cards "Em análise" e de reprovado SHALL mostrar a linha do tempo Enviado → Em análise (ou Reprovado) → Aprovado com as bolinhas ligadas por um traço e a etapa atual com halo, sem "Agora". O card "Em análise" SHALL NOT ter o link "Ver o que foi enviado".

No card de reprovado, com alguma etapa pendente, "Corrigir e reenviar" SHALL abrir essa etapa; sem nenhuma, o botão SHALL ser "Reenviar para análise" e enviar.

#### Scenario: Envio

- **WHEN** as quatro etapas estão concluídas e o motorista toca "Enviar para análise"
- **THEN** o app chama o `submit-onboarding` e a Início passa a mostrar "Em análise"

#### Scenario: Áreas faltando

- **WHEN** o back permite enviar, mas o motorista não tem nenhuma área
- **THEN** o botão continua "Continuar" e abre Áreas de atendimento

#### Scenario: Recusa do back

- **WHEN** o back responde 422 com `detail`
- **THEN** a Início mostra o `detail` no aviso

#### Scenario: Reprovado sem pendência

- **WHEN** o cadastro foi reprovado e todas as etapas estão concluídas
- **THEN** o card mostra "Reenviar para análise" e o toque envia de novo

### Requirement: M0 · Documentos

O atalho Documentos, a etapa Documentos e "Enviar novo documento" SHALL abrir a M0: uma folha sobre a Início com o título "Documentos" e as linhas "Pessoais" e "Vans", cada uma com o aviso de Dados profissionais (`VanepMenuWarningSubtitle`: "N pendentes", ou "Vence em N dias" sem pendência), sem "Em dia". Tocar numa linha SHALL fechar a folha e abrir Documentos pessoais (M1) ou Documentos das vans (M1b), com as pendências já carregadas. Os outros atalhos da Início continuam "Em breve".

#### Scenario: Pendências na M0

- **WHEN** falta a certidão criminal e as vans estão em dia
- **THEN** "Pessoais" mostra "1 pendente" e "Vans" fica sem aviso

#### Scenario: Escolha

- **WHEN** o motorista toca "Vans"
- **THEN** a folha fecha e abre Documentos das vans

### Requirement: Primeiros passos do responsável no mesmo padrão

O card de primeiros passos do responsável (Conta criada, Seu endereço, Quem vai na van, com a conclusão que já vinha do endereço pessoal e dos dependentes) SHALL usar o mesmo `VanepStepsCard` do cadastro do motorista: sobrelinha "Primeiros passos · N de 3", título, barra, bolinhas ligadas por traço, check nas concluídas, halo na atual sem "Agora", linha de apoio só na atual e o botão "Continuar", que abre a etapa atual. Seu endereço e Quem vai na van SHALL abrir os seus destinos ao toque; Conta criada não abre nada. O card SHALL NOT ter a frase "Com endereço e dependente cadastrados…".

#### Scenario: Responsável sem endereço

- **WHEN** um responsável recém-cadastrado abre a Início
- **THEN** o card mostra "Primeiros passos · 1 de 3", Seu endereço com o halo e "Para achar motoristas perto de você", e "Continuar" abre o endereço

## REMOVED Requirements

### Requirement: Card "Falta dizer onde você atende"

**Reason**: a etapa Áreas de atendimento do card de cadastro leva às áreas; o card do topo repetia o pedido em todas as abas.
**Migration**: o `ServiceAreasOnboardingBanner`, a lógica dele no `DriverShell` e as chaves `serviceAreasOnboarding*` saem. O motorista já aprovado sem área fica sem lembrete (decisão do dono).
