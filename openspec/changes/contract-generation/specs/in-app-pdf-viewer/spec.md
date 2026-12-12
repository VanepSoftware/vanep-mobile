## Purpose

Um visualizador de PDF compartilhado para o app inteiro, para que contratos e documentos do motorista abram dentro do app, e não no visualizador do sistema.

## ADDED Requirements

### Requirement: Visualizador de PDF compartilhado

`lib/core/ui/` SHALL ter a `VanepPdfView` (as páginas do PDF com zoom e rolagem vertical, o indicador "Página n de N" e um callback com a página atual e o total de páginas) e a `VanepPdfViewerPage` (a visualização numa página com app bar, título, legenda e ações opcionais). Elas SHALL ser o único código que importa o pacote de PDF (`pdfrx`). Os módulos SHALL NOT renderizar PDF de outro jeito (R10b); uma página com rodapé próprio, como as do contrato, SHALL usar a `VanepPdfView` dentro dela.

#### Scenario: Indicador de página

- **WHEN** um PDF de 5 páginas está na página 3
- **THEN** o indicador diz "Página 3 de 5" e o callback informa a página 3 de 5

#### Scenario: Arquivo ilegível

- **WHEN** o arquivo não é um PDF válido
- **THEN** a visualização mostra "Não deu para abrir o arquivo." em vez de quebrar

### Requirement: Documentos do motorista abrem o PDF no app

No fluxo de documentos do motorista, "Abrir PDF" na conferência do envio (M5) e "Ver arquivo" no detalhe de um documento SHALL abrir o PDF na `VanepPdfViewerPage`, e não no visualizador do sistema. Imagens continuam abrindo na tela de imagem do app que já existe. Quando nenhum outro código usar, `FileOpener`/`SystemFileOpener` e a dependência `open_filex` SHALL ser removidos (R43).

#### Scenario: PDF escolhido no celular

- **WHEN** o motorista escolhe o PDF do CRLV-e e toca em "Abrir PDF" na conferência do envio
- **THEN** o PDF abre dentro do app

#### Scenario: CNH enviada em PDF

- **WHEN** o motorista toca em "Ver arquivo" numa CNH enviada em PDF
- **THEN** o PDF é baixado com o acesso do motorista e abre dentro do app

#### Scenario: Download falha

- **WHEN** o arquivo não pode ser baixado
- **THEN** o app avisa sem sair do detalhe, como hoje
