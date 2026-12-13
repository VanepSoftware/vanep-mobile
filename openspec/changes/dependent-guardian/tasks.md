Issue no Genwork: **VAN-93**. Duas branches, nesta ordem, cada uma depois da branch da API correspondente: `feat/VAN-93-guardian-invite` e `feat/VAN-93-guardian-views`. Toda fase termina com `make lint` e `make test` verdes e espera o teste manual no aparelho e a aprovação explícita antes do commit (R27a).

## 1. Fase 1 — Convite e gestão pelo titular (`feat/VAN-93-guardian-invite`)

- [x] 1.1 Domínio: `DependentGuardian`, `GuardianPermissions`, `GuardianInvitePreview`, `GuardianFailure` e o contrato do repositório
- [x] 1.2 Dados: datasource e repositório; `dependent_guardian.not_found` vira "sem responsável"; 4xx com detalhe vira recusa com a mensagem da API; sem resposta vira falha de rede
- [x] 1.3 `DependentGuardianCubit` (carregar, rascunho das permissões, convidar, aprovar, salvar, remover; um pedido por vez) e `GuardianInviteCubit` (validar, aceitar, outro código)
- [x] 1.4 Telas do titular e do convidado; linha no detalhe do dependente e entrada na lista; textos em `app_pt.arb` e `app_en.arb`
- [x] 1.5 Testes de dados, cubits e telas, dos casos normais aos atípicos
- [x] 1.6 `make lint` e `make test`; prints e vídeo no emulador contra a API local
- [ ] 1.7 Teste manual e aprovação do desenvolvedor; abrir o PR

## 2. Fase 2 — Visão do convidado e do motorista (`feat/VAN-93-guardian-views`)

- [x] 2.1 Lista de dependentes compartilhados (`GET /api/dependent/shared`)
- [x] 2.2 Detalhe do convidado conforme as permissões; resumo do contrato; "Sair"
- [x] 2.3 Os dois responsáveis na lista de alunos do motorista
- [ ] 2.4 Teste manual no aparelho, aprovação do desenvolvedor, commit e PR (lint e testes já passam; prints em `evidencias/van93/f2-*`)
