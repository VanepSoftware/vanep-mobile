## Why

Pais separados acompanham o mesmo filho, cada um com a sua conta. Hoje o dependente só existe na conta de quem o cadastrou, e o outro responsável cadastra uma cópia (VAN-93). A API agora tem o responsável secundário: um titular, um secundário, convite por código e permissões escolhidas pelo titular.

## What Changes

- **Outro responsável (titular)**, aberto pela linha "Outro responsável" no detalhe do dependente:
  - sem ninguém: explicação, três permissões e "Gerar código de convite";
  - código válido: o código, a validade, "Compartilhar código", as permissões editáveis e "Cancelar convite" (com confirmação);
  - código vencido: aviso e "Gerar novo código";
  - aguardando aprovação: aviso com o nome de quem aceitou, "Aprovar" e "Recusar" (com confirmação);
  - ativo: nome, permissões editáveis com "Salvar permissões" e "Remover acesso" (com confirmação).
- **Código de responsável (convidado)**, aberto por "Tenho um código de outro responsável" na lista de dependentes: digita o código, vê de quem é e de qual criança, um aviso quando já cadastrou alguém com o mesmo nome e data de nascimento, e aceita. Depois do aceite, o titular precisa aprovar.
- Permissões: alterar os dias de aula, alterar dados e endereço, ver o contrato. Ver o dependente vem incluso.
- As recusas da API (código vencido, já usado, do próprio titular, dependente que já tem outro responsável) aparecem com a mensagem da API.

## Fora desta fase

A lista de dependentes compartilhados, o detalhe do convidado conforme as permissões, o resumo do contrato, o "sair" do convidado e os dois responsáveis na tela do motorista ficam na fase 2 (`feat/VAN-93-guardian-views`).

## Capabilities

### New Capabilities

- `dependent-guardian`: convite, aceite, aprovação, permissões e remoção do responsável secundário.
