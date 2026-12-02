## Purpose

Deixa o responsável ler o contrato gerado dentro do app antes de assinar, e deixa as duas partes abrir, compartilhar e salvar o PDF do contrato, quando o PDF está pronto. Canvas: Responsável · Estudo 3b, 3c, 4a, 4b, 4c.

## ADDED Requirements

### Requirement: Revisão do contrato

"Revisar e assinar" SHALL abrir "Revisar contrato", sem subtítulo, com o PDF do contrato no visualizador do app e, embaixo, a caixa "Li e concordo com os termos do contrato, incluindo as cláusulas em destaque." e o botão "Assinar contrato".

- A caixa SHALL ficar desabilitada, com a dica "Leia o contrato até o fim para habilitar a assinatura.", até a última página ter aparecido pelo menos uma vez.
- "Assinar contrato" SHALL habilitar só com a caixa marcada e SHALL abrir "Em breve" (assinatura é a VAN-32).
- As palavras "cláusulas em destaque" SHALL ser um link para a página de cláusulas em destaque.

#### Scenario: Não leu até o fim

- **WHEN** o responsável está na página 1 de 5
- **THEN** a caixa está desabilitada e a dica aparece

#### Scenario: Chegou à última página

- **WHEN** o responsável rola até a página 5 de 5 e volta para a página 2
- **THEN** a caixa continua habilitada

#### Scenario: Assinar ainda não existe

- **WHEN** a caixa está marcada e o responsável toca em "Assinar contrato"
- **THEN** "Em breve" abre

### Requirement: Visualizador do PDF do contrato

"Contrato em PDF" SHALL abrir uma página com o título "Contrato", o nome do arquivo como legenda e o PDF no visualizador do app, com "Compartilhar" (folha de compartilhar do sistema com o PDF) e "Baixar" (salvar uma cópia que a pessoa encontra fora do app). Enquanto baixa, a página SHALL mostrar "Abrindo o contrato…"; na falha, "Não foi possível abrir o contrato" — "Confira sua conexão e tente de novo." com "Tentar de novo", sem as ações de compartilhar e baixar.

#### Scenario: Carregando

- **WHEN** o PDF ainda está baixando
- **THEN** a página mostra "Abrindo o contrato…"

#### Scenario: Falha e tentar de novo

- **WHEN** o download falha e o responsável toca em "Tentar de novo" com a conexão de volta
- **THEN** o PDF abre

#### Scenario: Compartilhar

- **WHEN** o responsável toca em "Compartilhar"
- **THEN** a folha de compartilhar do sistema abre com o arquivo PDF

### Requirement: Só com o documento pronto

A revisão e o visualizador SHALL abrir só com o documento `ready`, e SHALL baixar o PDF pela versão dele (`readyVersion`). Se o `/document` responder 409 `contract.document.not_ready`, a página SHALL fechar e voltar ao detalhe, que recarrega o contrato e mostra o aviso do estado que vier. Esse caso SHALL NOT mostrar "Não foi possível abrir o contrato", que fica só para falha de rede ou de download.

#### Scenario: Tela velha

- **WHEN** o visualizador pede o PDF e o back responde 409 `contract.document.not_ready`
- **THEN** o visualizador fecha, o detalhe recarrega o contrato e mostra o aviso do documento, sem o erro de conexão

### Requirement: O mesmo visualizador para as duas partes

O motorista SHALL abrir o mesmo visualizador pelo detalhe do contrato dele. A revisão (caixa e "Assinar contrato") SHALL existir só para o responsável.

#### Scenario: Motorista abre o PDF

- **WHEN** o motorista toca em "Contrato completo em PDF"
- **THEN** o visualizador abre com "Compartilhar" e "Baixar", sem a caixa
