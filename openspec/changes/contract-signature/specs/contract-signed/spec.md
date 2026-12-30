## Purpose

Mostra o contrato assinado numa tela própria, para o responsável e para o motorista: o início do transporte, a outra parte, as assinaturas e o contrato, com a próxima ação de cada lado (design D12c). Segue o padrão das telas de cancelado e de bloqueio (`VanepOutcomeHeader`, `VanepTimeline`, `VanepBottomBar`). Canvas: Responsável · Assinatura 6b; Motorista · Assinatura 4b.

## ADDED Requirements

### Requirement: Quando a tela aparece

Com `ContractSignatureView.signed` (contrato `SIGNED` com `signature` e documento `ready`, inclusive se `signature.status` vier `NOT_SENT`), o detalhe SHALL dar lugar à tela própria do contrato assinado, montada por `contractSignedViewOf`. Nos outros estados, `contractSignedViewOf` SHALL devolver `null`. `ACTIVE` e os status seguintes SHALL continuar no detalhe, com a linha de situação da VAN-31.

#### Scenario: Finalizando vira assinado

- **WHEN** o detalhe está em `finishing` e a leitura seguinte devolve o contrato `SIGNED`
- **THEN** a tela própria "Contrato assinado!" entra no lugar do detalhe

#### Scenario: Contrato em vigor

- **WHEN** o contrato está `ACTIVE`
- **THEN** o detalhe continua com a linha de situação da VAN-31

### Requirement: Conteúdo da tela

A tela SHALL ter, nesta ordem:

- o X no cabeçalho;
- "Contrato assinado!" com o ícone de concluído, sem subtítulo;
- o card do início, com o mês abreviado sobre o dia, "Início do transporte" e "{dia da semana}, {dia} de {mês}";
- a outra parte: "Seu motorista" (nome e "{modelo} · {placa}") para o responsável, "Responsável" (nome e "Responsável por {alunos}") para o motorista;
- "Assinaturas": "Aceite da proposta" e cada assinatura na ordem (responsável, depois motorista), com o horário;
- "Contrato": a linha do PDF (design D10) e "Valor", "Aluno(s)" e "Período".

#### Scenario: Responsável

- **WHEN** o responsável abre um contrato assinado que começa em 1º de fevereiro de 2027, com o motorista "João Pedro Lima" e a van "Master · QJK2D87"
- **THEN** a tela mostra "Segunda, 1º de fevereiro", "Seu motorista", "João Pedro Lima", "Master · QJK2D87", "Você assinou" e "João Pedro Lima assinou"

#### Scenario: Motorista com dois alunos

- **WHEN** o motorista abre um contrato assinado de Pedro e Ana com a responsável "Maria Oliveira"
- **THEN** a tela mostra "Responsável", "Maria Oliveira" e "Responsável por Pedro e Ana"

#### Scenario: Assinado antes da assinatura eletrônica

- **WHEN** o contrato está `SIGNED` sem `signedPdfSha256` e sem os horários das assinaturas
- **THEN** "Assinaturas" mostra só "Aceite da proposta", e a linha do PDF é "Contrato completo em PDF" e abre o original

### Requirement: Ações e saída

O rodapé SHALL ter "Falar com o motorista" (responsável) ou "Ver alunos da van" (motorista), com os destinos do design D13, e o link "Ver contrato completo", que abre o contrato em modo consulta. A linha do PDF SHALL abrir o visualizador como no detalhe. O X SHALL fechar a tela e voltar para onde a pessoa abriu o contrato.

#### Scenario: Ver o contrato completo

- **WHEN** a pessoa toca em "Ver contrato completo" e depois volta
- **THEN** abre o contrato em modo consulta, e voltar traz a tela do assinado de novo

#### Scenario: Fechar

- **WHEN** a pessoa toca no X
- **THEN** a tela fecha e volta para onde ela abriu o contrato
