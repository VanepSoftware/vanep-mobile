## Purpose

Mostra ao motorista o contrato gerado quando a família aceitou, com o endereço completo de embarque, que só chega com o contrato. Canvas: Motorista · Estudo 9.

## ADDED Requirements

### Requirement: Entrada pela proposta aceita

A página de proposta do motorista, para uma proposta `ACCEPTED` com `contractToken`, SHALL mostrar "Ver contrato", que abre o detalhe do contrato.

#### Scenario: A família aceitou

- **WHEN** o motorista abre uma proposta que a família aceitou
- **THEN** "Ver contrato" abre o contrato gerado

### Requirement: Detalhe do contrato do motorista

O detalhe do contrato do motorista SHALL usar a mesma página do responsável (design D7) e mostrar, de cima para baixo:

- o cabeçalho "Contrato", sem subtítulo;
- a linha de situação: em `AWAITING_SIGNATURES`, "Aguardando <primeiro nome do responsável> assinar" com o ícone de ampulheta, sem contagem de horas;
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
