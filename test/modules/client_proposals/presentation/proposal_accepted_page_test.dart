import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/core/ui/vanep_current_dot.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_accepted_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';

const nbsp = ' ';

void main() {
  final accepted = TestProposal(
    token: testVersion2.token,
    version: 2,
    status: ProposalStatus.accepted,
    installmentAmountCents: 30000,
    startsOn: DateTime(2027, 2, 15),
    acceptedAt: DateTime(2026, 10, 25, 13, 40),
    items: testVersion2.items,
    contractToken: 'contract-1',
  );
  late List<String> openedContracts;

  Future<void> pumpAccepted(WidgetTester tester) async {
    openedContracts = [];
    tester.view.physicalSize = const Size(430, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProposalAcceptedPage(
                  request: testProposalForSiblings,
                  proposal: accepted,
                  onOpenContract: openedContracts.add,
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await settleRoute(tester);
  }

  testWidgets('says the contract is being prepared and sums up the terms', (
    tester,
  ) async {
    await pumpAccepted(tester);

    expect(find.text('Proposta aceita'), findsOneWidget);
    expect(find.text('Estamos preparando o seu contrato.'), findsOneWidget);
    expect(find.text('Contrato gerado para assinatura.'), findsNothing);
    expect(find.text('Resumo'), findsOneWidget);
    expect(find.text('R\$${nbsp}300/mês · 12x'), findsOneWidget);
    expect(find.text('15 fev a 17 dez 2027'), findsOneWidget);
    expect(find.text('Seg a sex · ida e volta'), findsOneWidget);
  });

  testWidgets('lists the next steps with the acceptance date only', (
    tester,
  ) async {
    await pumpAccepted(tester);

    expect(find.text('Próximas etapas'), findsOneWidget);
    expect(find.text('Aceite da proposta'), findsOneWidget);
    expect(find.text('25/10 13:40'), findsOneWidget);
    expect(find.text('Documento do contrato'), findsOneWidget);
    expect(find.text('Leva só alguns segundos'), findsOneWidget);
    expect(find.text('Gerando'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Sua assinatura'), findsOneWidget);
    final currentDots = tester
        .widgetList<VanepCurrentDot>(find.byType(VanepCurrentDot))
        .where((dot) => dot.isCurrent);
    expect(currentDots.single.semanticLabel, 'Etapa atual');
    expect(
      tester.getTopLeft(find.text('Documento do contrato')).dy,
      lessThan(tester.getTopLeft(find.text('Sua assinatura')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Aceite da proposta')).dy,
      lessThan(tester.getTopLeft(find.text('Documento do contrato')).dy),
    );
    expect(find.text('Assinatura do motorista'), findsOneWidget);
    expect(find.text('Início das viagens'), findsOneWidget);
    expect(find.text('15 fev 2027'), findsOneWidget);
    expect(
      find.text(
        'Ao assinar o contrato, as outras negociações de Ana e Pedro são encerradas.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('your signature has no deadline before the PDF', (tester) async {
    await pumpAccepted(tester);

    expect(find.text('Sua assinatura'), findsOneWidget);
    expect(find.textContaining('Falta'), findsNothing);
    expect(find.textContaining('prazo'), findsNothing);
  });

  testWidgets('view contract opens the contract and sign later closes', (
    tester,
  ) async {
    await pumpAccepted(tester);

    expect(find.text('Revisar e assinar contrato'), findsNothing);
    await tester.tap(find.text('Ver contrato'));
    await settleRoute(tester);
    expect(openedContracts, ['contract-1']);
    expect(find.byType(VanepComingSoonPage), findsNothing);

    await tester.tap(find.text('Assinar depois'));
    await settleRoute(tester);

    expect(find.byType(ProposalAcceptedPage), findsNothing);
  });

  testWidgets('the close button leaves the page', (tester) async {
    await pumpAccepted(tester);

    await tester.tap(find.byType(CloseButton));
    await settleRoute(tester);

    expect(find.byType(ProposalAcceptedPage), findsNothing);
  });
}

// The step of the contract document spins, so the page never settles.
Future<void> settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}
