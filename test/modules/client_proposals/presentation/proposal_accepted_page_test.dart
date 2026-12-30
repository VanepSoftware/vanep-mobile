import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_accepted_page.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_status.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';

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

  Future<void> pumpAccepted(
    WidgetTester tester, {
    AcceptedDocumentStep documentStep = AcceptedDocumentStep.generating,
    DateTime? documentReadyAt,
    String? signatureHoursLeft,
    DateTime? now,
  }) async {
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
                  documentStep: documentStep,
                  documentReadyAt: documentReadyAt,
                  signatureHoursLeft: signatureHoursLeft,
                  clock: () => now ?? DateTime(2026, 10, 25, 15),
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

  testWidgets('lists what is left until the first trip', (tester) async {
    await pumpAccepted(tester);

    expect(find.text('Proposta aceita!'), findsOneWidget);
    expect(find.text('Agora falta assinar o contrato.'), findsOneWidget);
    final steps = [
      'Proposta aceita',
      'Contrato quase pronto',
      'Você assina',
      'Motorista assina',
      'Primeira viagem',
    ];
    final tops = [
      for (final step in steps) tester.getTopLeft(find.text(step)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('hoje, 13:40'), findsOneWidget);
    expect(find.text('Leva alguns segundos'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Em até 48 horas'), findsOneWidget);
    expect(find.text('15 fev 2027'), findsOneWidget);
    expect(
      find.text(
        'Ao assinar o contrato, as outras negociações de Ana e Pedro são '
        'encerradas.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('opened another day, the acceptance shows its date', (
    tester,
  ) async {
    await pumpAccepted(tester, now: DateTime(2026, 10, 26, 8));

    expect(find.text('25/10 13:40'), findsOneWidget);
  });

  bool isCurrent(WidgetTester tester, String label) {
    final row = tester.widget<VanepTimelineRow>(
      find.ancestor(
        of: find.text(label),
        matching: find.byType(VanepTimelineRow),
      ),
    );
    return row.entry.state == VanepTimelineState.current;
  }

  testWidgets('a ready PDF moves on to your signature', (tester) async {
    await pumpAccepted(
      tester,
      documentStep: AcceptedDocumentStep.ready,
      documentReadyAt: DateTime(2026, 10, 25, 13, 41),
    );

    expect(
      find.text('O contrato já está pronto para assinar.'),
      findsOneWidget,
    );
    expect(find.text('hoje, 13:41'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(isCurrent(tester, 'Contrato pronto'), isFalse);
    expect(isCurrent(tester, 'Você assina'), isTrue);
    expect(find.text('Em até 48 horas'), findsNothing);
    expect(find.textContaining('Falta'), findsNothing);
    expect(find.text('Ver contrato'), findsOneWidget);
  });

  testWidgets('your signature shows the hours left once they run', (
    tester,
  ) async {
    await pumpAccepted(
      tester,
      documentStep: AcceptedDocumentStep.ready,
      signatureHoursLeft: '47 h',
    );

    expect(find.text('Faltam 47 h'), findsOneWidget);
  });

  testWidgets('the hours wait for the PDF', (tester) async {
    await pumpAccepted(tester, signatureHoursLeft: '47 h');

    expect(find.textContaining('Faltam'), findsNothing);
  });

  testWidgets('a slow PDF stops spinning and says it is late', (tester) async {
    await pumpAccepted(tester, documentStep: AcceptedDocumentStep.slow);

    expect(
      find.text(
        'Está demorando mais que o normal. Avisamos quando ficar pronto.',
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(isCurrent(tester, 'Contrato quase pronto'), isTrue);
    expect(isCurrent(tester, 'Você assina'), isFalse);
  });

  testWidgets('a PDF that failed stops spinning and says the team is on it', (
    tester,
  ) async {
    await pumpAccepted(tester, documentStep: AcceptedDocumentStep.unavailable);

    expect(
      find.text(
        'A equipe Vanep já está resolvendo. Avisamos quando ficar pronto.',
      ),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(isCurrent(tester, 'Contrato com problema'), isTrue);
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

// The step of the contract document may spin, so the page never settles.
Future<void> settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}
