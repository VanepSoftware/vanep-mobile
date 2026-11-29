## Purpose

Mostra ao responsável o contrato gerado no aceite, com o que ele está contratando, as cláusulas em destaque e o PDF, e leva à revisão. Assinar e recusar ainda não são construídos. Canvas: Responsável · Estudo 3 e 3a.

## ADDED Requirements

### Requirement: Detalhe do contrato

O detalhe do contrato SHALL carregar o contrato e, quando ele tem `document`, o resumo (sem documento o back não tem resumo e o detalhe SHALL abrir mesmo assim, sem as linhas Van e Taxa de reserva e sem "Cláusulas em destaque"), e mostrar, de cima para baixo:

- o cabeçalho "Contrato", sem subtítulo;
- a linha de situação (próximo requisito);
- "Resumo do contrato": o total em destaque ("R$ 3.600"), "R$ 300/mês · 12x · todo dia 10" e as linhas Motorista, Van ("Master · QJK2D87"), Período ("1 fev a 17 dez 2027") e Taxa de reserva (só quando houver);
- "Aluno" (ou "Alunos"): um card por aluno, com o nome completo, a escola e o turno ("Colégio Delta · tarde"; só a escola quando o aluno anda em mais de um turno), "Embarque" (rua, número e complemento) e "Dias e horários", sempre uma tabela com os horários exatos que o motorista combinou na proposta: uma linha por dia com viagem ("Seg", "Ter"…), uma coluna por trecho que o aluno faz ("Ida", "Volta"; o trecho que ele nunca faz não tem coluna) e "—" onde o dia não tem aquele trecho. A tabela é a mesma com dias iguais ou diferentes;
- "Partes": o responsável ("Responsável") e o motorista ("Motorista"), com avatar de iniciais, uma linha divisória entre eles e sem CPF;
- as linhas "Cláusulas em destaque" e "Contrato em PDF" (esta só quando o contrato tem `document`; contratos criados pelo admin podem não ter);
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

A situação SHALL ser uma linha, não um card. Em `AWAITING_SIGNATURES`, o responsável vê "Aguardando sua assinatura" com "Em seguida, o motorista assina."; os outros status usam o rótulo de um formatador só. Nenhuma contagem de horas SHALL aparecer.

#### Scenario: Recém-gerado

- **WHEN** o contrato está `AWAITING_SIGNATURES`
- **THEN** a linha diz "Aguardando sua assinatura", sem horas restantes

### Requirement: Ações

Em `AWAITING_SIGNATURES` e com o PDF gerado (`document` presente), o rodapé SHALL mostrar "Recusar contrato" (secundário, texto de perigo) e "Revisar e assinar" (principal). "Revisar e assinar" SHALL abrir a revisão do contrato. "Recusar contrato" SHALL abrir "Em breve". Os outros status SHALL ficar sem rodapé.

#### Scenario: Contrato sem documento

- **WHEN** o contrato não tem `document`
- **THEN** o detalhe abre sem pedir o resumo, e não aparecem "Contrato em PDF", "Cláusulas em destaque", as linhas Van e Taxa de reserva nem o rodapé de assinatura

#### Scenario: Recusar ainda não existe

- **WHEN** o responsável toca em "Recusar contrato"
- **THEN** "Em breve" abre e o contrato não muda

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
