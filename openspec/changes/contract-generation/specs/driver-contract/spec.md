## Purpose

Mostra ao motorista o contrato gerado quando a família aceitou, com o endereço completo de embarque, que só chega com o contrato, também enquanto o back gera o PDF. Canvas: Motorista · Estudo 9, 9a e 9b.

## ADDED Requirements

### Requirement: Entrada pela proposta aceita

A página de proposta do motorista, para uma proposta `ACCEPTED` com `contractToken`, SHALL mostrar "Ver contrato", que abre o detalhe do contrato.

#### Scenario: A família aceitou

- **WHEN** o motorista abre uma proposta que a família aceitou
- **THEN** "Ver contrato" abre o contrato gerado, mesmo com o documento ainda `pending`

### Requirement: Detalhe do contrato do motorista

O detalhe do contrato do motorista SHALL usar a mesma página do responsável (design D7) e mostrar, de cima para baixo:

- o cabeçalho "Contrato", sem subtítulo;
- a linha de situação: em `AWAITING_SIGNATURES`, "Aguardando <primeiro nome do responsável> assinar" com o ícone de ampulheta, sem contagem de horas, só com o documento `ready` ou sem documento (requisito "Documento em preparação para o motorista");
- "Resumo do contrato": total, "R$ 620/mês · 12x · todo dia 10", Van, Período, Taxa de reserva (quando houver);
- "Alunos": um bloco por item, separados por uma linha divisória, com "<nome completo> · <escola>" e embaixo a mesma tabela "Dias e horários" do responsável;
- "Embarque": Endereço (completo, do item), com a nota "O endereço completo chega só com o contrato.";
- "Partes": o responsável ("Responsável") e o motorista ("Motorista · você"), com uma linha divisória entre eles;
- as linhas "Cláusulas em destaque" ("O que a família lê antes de assinar") e "Contrato completo em PDF" ("Ler, baixar ou compartilhar").

O motorista SHALL NOT ver as ações do responsável ("Revisar e assinar", "Recusar contrato"). A idade do aluno e a situação de assinatura de cada parte SHALL NOT aparecer (o back não manda).

#### Scenario: Dois irmãos

- **WHEN** o contrato é do Theo e da Alice
- **THEN** "Alunos" tem dois blocos, cada um com o nome completo do aluno e a própria tabela de dias e horários

#### Scenario: Esperando a família

- **WHEN** o contrato está `AWAITING_SIGNATURES` e a responsável é a Paula Andrade
- **THEN** a linha de situação diz "Aguardando Paula assinar"

### Requirement: Documento em preparação para o motorista

Com `document` fora de `ready`, o detalhe do motorista SHALL desabilitar "Contrato completo em PDF" e mostrar um aviso, azul de informação em `pending` e âmbar de atenção em `failed`/`unknown`; "Cláusulas em destaque" SHALL continuar liberada. A consulta automática SHALL ser a mesma do responsável (client-contract, "Consulta automática do documento").

| Estado | Aviso | "Contrato completo em PDF" |
|---|---|---|
| `pending` | azul, spinner, "Gerando o documento" — "O responsável assina primeiro, depois você." | desabilitada, "Gerando…" |
| `pending`, consultas esgotadas | o mesmo aviso, com o botão "Atualizar" dentro dele | desabilitada, "Gerando…" |
| `failed` ou `unknown` | âmbar, "O documento ainda não está pronto" — "O documento está com a equipe Vanep. Nada muda no que foi combinado." | desabilitada, "Indisponível no momento" |

A linha de situação "Aguardando <primeiro nome> assinar" SHALL NOT aparecer com o documento fora de `ready`: o topo do detalhe SHALL ter só o aviso do documento. O aviso de `pending` continua com "O responsável assina primeiro, depois você.", que explica a ordem, sem dizer que alguém já pode assinar. Com `ready`, o detalhe SHALL ficar como sem esta regra.

#### Scenario: A família acabou de aceitar

- **WHEN** o motorista abre o contrato com o documento `pending`
- **THEN** o aviso azul "Gerando o documento" aparece e "Contrato completo em PDF" diz "Gerando…" e não abre

#### Scenario: Sem linha de situação antes do PDF

- **WHEN** o contrato da Paula Andrade está `AWAITING_SIGNATURES` com o documento `failed`
- **THEN** "Aguardando Paula assinar" não aparece, e o topo do detalhe mostra só o aviso "O documento ainda não está pronto"

#### Scenario: PDF falhou

- **WHEN** o documento está `failed`
- **THEN** o aviso âmbar "O documento ainda não está pronto" aparece e "Contrato completo em PDF" diz "Indisponível no momento"
