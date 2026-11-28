## Purpose

Agrupa o card de cadastro incompleto da Início do motorista nas 4 etapas do estudo, para o endereço pessoal (agora obrigatório para enviar proposta) fazer parte de "Seus dados". Canvas: Motorista · Estudo 8c.

## ADDED Requirements

### Requirement: Quatro etapas de cadastro

O `DriverIncompleteCard` SHALL listar, em ordem e numeradas: "Seus dados", "Sua van", "Documentos" e "Áreas de atendimento", com a sobrelinha "Cadastro", o título "Complete seu cadastro" (no lugar de "Complete seu cadastro para aparecer na busca"), a ação "Continuar", que abre Documentos como hoje, e o rodapé "Depois do envio, a análise leva até 2 dias úteis.".

O canvas marca a etapa atual com uma linha de apoio e "Agora", mostra "2 de 4" e marca as etapas concluídas. O back não expõe a conclusão por etapa, e o card de hoje lista as etapas de forma neutra pelo mesmo motivo. Então as etapas SHALL continuar neutras: sem "Agora", sem linha de apoio, sem contagem e sem checks. O `TODO(VAN-66)` que já existe SHALL continuar acima do card e dizer que a etapa atual, a linha de apoio dela ("Seus dados: pessoais, endereço e perfil"; "Documentos: CNH, seus documentos e os da van"), a contagem e os checks chegam com esse endpoint.

#### Scenario: Quatro etapas

- **WHEN** um motorista com cadastro incompleto abre a Início
- **THEN** o card lista as quatro etapas em ordem e "Continuar"

#### Scenario: Etapas antigas saem

- **WHEN** o card aparece
- **THEN** nenhum dos seis rótulos antigos aparece, e as chaves deles no ARB não existem mais
