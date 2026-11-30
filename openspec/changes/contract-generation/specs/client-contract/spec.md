## Purpose

Mostra ao responsável o contrato gerado no aceite, com o que ele está contratando, as cláusulas em destaque e o PDF, e leva à revisão quando o PDF está pronto. Enquanto o back gera o PDF, avisa e consulta sozinho. Assinar e recusar ainda não são construídos. Canvas: Responsável · Estudo 3, 3a e 5a–5c.

## ADDED Requirements

### Requirement: Detalhe do contrato

O detalhe do contrato SHALL carregar o contrato e, quando ele tem `document` em qualquer estado, o resumo (sem documento o back não tem resumo e o detalhe SHALL abrir mesmo assim, sem as linhas Van e Taxa de reserva e sem "Cláusulas em destaque"), e mostrar, de cima para baixo:

- o cabeçalho "Contrato", sem subtítulo;
- o aviso do documento, quando ele não está pronto (requisito "Documento em preparação");
- a linha de situação (próximo requisito), que não aparece enquanto o documento não está pronto;
- "Resumo do contrato": o total em destaque ("R$ 3.600"), "R$ 300/mês · 12x · todo dia 10" e as linhas Motorista, Van ("Master · QJK2D87"), Período ("1 fev a 17 dez 2027") e Taxa de reserva (só quando houver);
- "Aluno" (ou "Alunos"): um card por aluno, com o nome completo, a escola e o turno ("Colégio Delta · tarde"; só a escola quando o aluno anda em mais de um turno), "Embarque" (rua, número e complemento) e "Dias e horários", sempre uma tabela com os horários exatos que o motorista combinou na proposta: uma linha por dia com viagem ("Seg", "Ter"…), uma coluna por trecho que o aluno faz ("Ida", "Volta"; o trecho que ele nunca faz não tem coluna) e "—" onde o dia não tem aquele trecho. A tabela é a mesma com dias iguais ou diferentes;
- "Partes": o responsável ("Responsável") e o motorista ("Motorista"), com avatar de iniciais, uma linha divisória entre eles e sem CPF;
- as linhas "Cláusulas em destaque" e "Contrato em PDF" (esta só quando o contrato tem `document`; contratos criados pelo admin podem não ter; fora de `ready` ela fica desabilitada, requisito "Documento em preparação");
- a nota "Alterações de escola, endereço ou dias exigem aditivo aceito pelas duas partes.";
- as ações (requisito "Ações").

A lista de parcelas, a janela de embarque, o CPF mascarado e o aviso de retirada de outras propostas SHALL NOT aparecer (o back não manda).

#### Scenario: Quarta só ida

- **WHEN** o item tem ida de segunda a sexta e volta segunda, terça, quinta e sexta
- **THEN** a tabela tem uma linha de "Seg" a "Sex" e a linha "Qua" mostra "—" na coluna "Volta"

#### Scenario: Sem taxa de reserva

- **WHEN** o resumo não tem `enrollmentFee`
- **THEN** a linha "Taxa de reserva" não aparece

#### Scenario: Carregando e falha

- **WHEN** uma das duas requisições falha
- **THEN** a página mostra o estado de erro compartilhado com "Tentar de novo", que recarrega as duas

### Requirement: Linha de situação

A situação SHALL ser uma linha, não um card. Em `AWAITING_SIGNATURES`, o responsável vê "Aguardando sua assinatura" com "Em seguida, o motorista assina."; os outros status usam o rótulo de um formatador só. Nenhuma contagem de horas SHALL aparecer. Com o documento fora de `ready` (`pending`, consultas esgotadas, `failed` ou `unknown`), a linha de situação SHALL NOT aparecer: sem o PDF ninguém assina, e o topo do detalhe SHALL ter só o aviso do documento. Sem documento (contrato do admin), a linha aparece como antes.

#### Scenario: Recém-gerado

- **WHEN** o contrato está `AWAITING_SIGNATURES`
- **THEN** a linha diz "Aguardando sua assinatura", sem horas restantes

#### Scenario: PDF ainda não existe

- **WHEN** o contrato está `AWAITING_SIGNATURES` com o documento `pending`
- **THEN** "Aguardando sua assinatura" e "Em seguida, o motorista assina." não aparecem, e o topo do detalhe mostra só o aviso "Gerando o documento do contrato"

### Requirement: Ações

Em `AWAITING_SIGNATURES` e com o documento `ready`, o rodapé SHALL mostrar "Recusar contrato" (secundário, texto de perigo) e "Revisar e assinar" (principal). Com o documento fora de `ready`, o rodapé SHALL ter só o botão desabilitado do requisito "Documento em preparação"; nenhum caminho SHALL levar à revisão ou à assinatura. "Revisar e assinar" SHALL abrir a revisão do contrato. "Recusar contrato" SHALL abrir "Em breve". Os outros status SHALL ficar sem rodapé.

#### Scenario: Contrato sem documento

- **WHEN** o contrato não tem `document`
- **THEN** o detalhe abre sem pedir o resumo, e não aparecem "Contrato em PDF", "Cláusulas em destaque", as linhas Van e Taxa de reserva nem o rodapé de assinatura

#### Scenario: PDF ainda sendo gerado

- **WHEN** o contrato está `AWAITING_SIGNATURES` com o documento `pending`
- **THEN** não aparecem "Revisar e assinar" nem "Recusar contrato", e o rodapé mostra "Gerando documento…" desabilitado

#### Scenario: Recusar ainda não existe

- **WHEN** o responsável toca em "Recusar contrato"
- **THEN** "Em breve" abre e o contrato não muda

### Requirement: Documento em preparação

Em `AWAITING_SIGNATURES` com `document` fora de `ready`, o detalhe SHALL mostrar um aviso no topo, desabilitar a linha "Contrato em PDF" e liberar "Cláusulas em destaque". O aviso SHALL ser azul de informação enquanto o documento está `pending` e âmbar de atenção só em `failed`/`unknown`; o botão do rodapé SHALL ser cinza e desabilitado:

| Estado | Aviso | Rodapé | "Contrato em PDF" |
|---|---|---|---|
| `pending` | azul, spinner, "Gerando o documento do contrato" — "Leva só alguns segundos. Enquanto isso, você já pode ler as cláusulas em destaque." | "Gerando documento…", desabilitado, com spinner | desabilitada, "Gerando…" |
| `pending`, consultas esgotadas | azul, relógio, "Está demorando mais que o normal" — "Pode continuar usando o app. Avisamos você quando o contrato estiver pronto para revisar.", com o botão "Atualizar" dentro do aviso | igual ao `pending` | igual ao `pending` |
| `failed` ou `unknown` | âmbar, ícone de documento, "O documento ainda não está pronto" — "Houve um problema com o PDF e a equipe Vanep já está resolvendo. O combinado não muda. Avisamos quando estiver pronto." | "Documento indisponível", desabilitado, sem spinner | desabilitada, "Indisponível no momento" |

Com `ready`, o detalhe SHALL ficar como sem esta regra. O app SHALL NOT oferecer "tentar de novo" a geração do PDF.

#### Scenario: Recém-aceito

- **WHEN** o responsável abre o contrato logo depois do aceite e o documento está `pending`
- **THEN** o aviso azul "Gerando o documento do contrato" aparece, "Contrato em PDF" diz "Gerando…" e "Cláusulas em destaque" abre as cláusulas

#### Scenario: PDF falhou

- **WHEN** o documento está `failed`
- **THEN** o aviso âmbar "O documento ainda não está pronto" aparece, o rodapé mostra "Documento indisponível" desabilitado e nenhum botão tenta gerar de novo

### Requirement: Consulta automática do documento

Com o documento `pending`, o detalhe SHALL recarregar o contrato (só o contrato, não o resumo) 1, 2, 3, 5, 8 e 13 s depois, cada espera contada da resposta anterior, só com a tela aberta e o app em primeiro plano, e SHALL parar ao sair da tela ou ao receber `ready`, `failed` ou `unknown`. Esgotadas as seis consultas com o documento ainda `pending`, o detalhe SHALL mostrar o estado "demorando". O recarregamento SHALL ser silencioso: a página não volta para "carregando", e uma falha de rede no meio conta só como uma tentativa.

- Ao voltar para o primeiro plano com a tela aberta e o documento fora de `ready`, o detalhe SHALL recarregar uma vez; com `pending`, as consultas que faltavam SHALL continuar.
- "Puxar para atualizar" e o "Atualizar" do aviso SHALL recarregar o contrato em qualquer estado, sem reiniciar as consultas.
- `failed` SHALL NOT ter consulta automática.

#### Scenario: Fica pronto na segunda consulta

- **WHEN** o documento está `pending` e a segunda consulta (3 s depois de abrir) volta `ready`
- **THEN** o aviso some, "Revisar e assinar" aparece e não há mais consultas

#### Scenario: Demorando

- **WHEN** as seis consultas voltam `pending`
- **THEN** o aviso vira "Está demorando mais que o normal", com "Atualizar", e nenhuma consulta nova acontece sozinha

#### Scenario: App em segundo plano

- **WHEN** o responsável troca de app com o documento `pending` e volta 20 s depois
- **THEN** nenhuma consulta aconteceu em segundo plano, e o detalhe recarrega uma vez ao voltar

#### Scenario: Saiu da tela

- **WHEN** o responsável volta da tela de detalhe com o documento `pending`
- **THEN** nenhuma consulta acontece depois disso

### Requirement: Aviso de contrato pronto

O push `CONTRACT_DOCUMENT_READY`, que o back manda ao responsável só quando o PDF atrasou, SHALL aparecer com o título e o corpo do back, como os outros pushes, e tocar nele SHALL só abrir o app (a navegação pelo push é a VAN-100). O app SHALL NOT tratar esse tipo como o alvo de contrato que já existe.

#### Scenario: PDF pronto depois de uma falha

- **WHEN** o push `CONTRACT_DOCUMENT_READY` chega com o app em primeiro plano
- **THEN** a notificação "Seu contrato está pronto" aparece, e tocar nela não abre nenhuma tela específica

### Requirement: Cláusulas em destaque

"Cláusulas em destaque" SHALL abrir uma página com o título "Cláusulas em destaque", sem subtítulo, e a introdução "Cláusulas que limitam direitos do contratante, em destaque conforme o Código de Defesa do Consumidor (art. 54, § 4º).", seguida de cada cláusula do resumo com título e texto, na ordem do back.

#### Scenario: Cláusulas do back

- **WHEN** o resumo tem seis cláusulas
- **THEN** a página lista os seis títulos e textos exatamente como vieram

### Requirement: Entrada pela aba Vans

No detalhe da van da aba Vans, a linha "Contrato" SHALL abrir o detalhe do contrato do contrato que o `client_vans` escolheu para a van. A folha resumida de contrato que essa linha abre hoje SHALL ser removida, com as chaves de ARB que só ela usa (R43).

#### Scenario: Contrato pela van

- **WHEN** o responsável abre a van do Pedro e toca em "Contrato"
- **THEN** o detalhe do contrato abre, e nenhuma folha resumida aparece

#### Scenario: Van sem contrato

- **WHEN** o vínculo da van não tem contrato
- **THEN** a linha "Contrato" continua como hoje, sem abrir o detalhe
