## Purpose

Define as adaptações na tela de detalhe do contrato (`11.4` em `ContractDetailPage`) quando o contrato foi originado de uma renovação aceita (`contract.renewal != null`).

## ADDED Requirements

### Requirement: Assinaturas exibe as etapas de renovação aceita e novo contrato

Quando `contract.renewal != null`, o bloco `Assinaturas` SHALL incluir a etapa concluída `"Renovação aceita"` (com a data de aceite) antes das linhas de assinatura das partes, e a etapa `"Novo contrato"` (com a data `startsOn`) ao final.

#### Scenario: Contrato renovado na vez do motorista mostra etapa Renovação aceita

- **WHEN** o motorista abre um contrato com `renewal != null` aguardando sua assinatura
- **THEN** o bloco `Assinaturas` mostra `"Renovação aceita"`, `"Responsável assinou"`, `"Você assina"` e `"Novo contrato"`

### Requirement: Seção O que muda exibe comparação de valor e nota do reajuste sem inventar comissão

Quando `contract.renewal != null`, `ContractDetailPage` SHALL exibir a seção `"O que muda"` entre `"Assinaturas"` e `"Resumo do contrato"`, contendo a linha `"Valor"` (`R$ {previousInstallmentAmount} → R$ {installmentAmount}`) e a nota informativa do reajuste (`"Reajuste de {rate}%, pelo IPCA."`, `"Sem reajuste (valor mantido)."` ou `"Reajuste de {rate}%."`). A linha `"Você recebe"` NÃO SHALL ser exibida enquanto não houver taxa de plataforma na API.

#### Scenario: Contrato renovado com IPCA 4,5% mostra comparação de valor

- **WHEN** `contract.renewal` tem `previousInstallmentAmount = 35000` (`R$ 350`), `installmentAmount = 36600` (`R$ 366`), `adjustmentType = ipca` e `adjustmentRate = 4.50`
- **THEN** a seção `"O que muda"` exibe `"Valor"` com `"R$ 350"` → `"R$ 366"` e a nota `"Reajuste de 4,5%, pelo IPCA."`
- **AND** nenhuma linha `"Você recebe"` com valor inventado é exibida
