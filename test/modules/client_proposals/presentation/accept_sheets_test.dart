import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/accept_rejection_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/accept_consent_sheet.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/accept_rejection_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../client_proposals_fixtures.dart';

final proposalForPedro = TestProposal(
  installments: 12,
  installmentAmountCents: 30000,
  startsOn: DateTime(2027, 2, 1),
  validUntil: DateTime(2026, 10, 21, 12),
  items: [TestProposalItem(dependentFirstName: 'Pedro')],
);

void main() {
  group('the consent sheet', () {
    Future<void> pumpConsent(
      WidgetTester tester,
      Proposal proposal, {
      List<Object?>? results,
    }) async {
      final answers = results ?? <Object?>[];
      await tester.pumpWidget(
        localizedHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => answers.add(
                await showAcceptConsentSheet(
                  context,
                  driverName: 'João Pedro Lima',
                  proposal: proposal,
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
    }

    VanepPrimaryButton acceptButton(WidgetTester tester) =>
        tester.widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton));

    testWidgets('opens unchecked with the terms and accept disabled', (
      tester,
    ) async {
      await pumpConsent(tester, proposalForPedro);

      expect(find.text('Aceitar proposta'), findsOneWidget);
      expect(find.text('João Pedro Lima'), findsOneWidget);
      expect(find.textContaining('/mês · 12x'), findsOneWidget);
      expect(find.text('1 fev 2027'), findsOneWidget);
      expect(
        find.text(
          'Autorizo o compartilhamento dos dados de Pedro com o motorista',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Nome, escola e endereço de embarque, exclusivamente para a '
          'prestação do serviço (LGPD).',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(acceptButton(tester).onPressed, isNull);
    });

    testWidgets('names both children of the proposal', (tester) async {
      await pumpConsent(tester, testVersion2);

      expect(
        find.text(
          'Autorizo o compartilhamento dos dados de Ana e Pedro com o motorista',
        ),
        findsOneWidget,
      );
    });

    testWidgets('checking the box enables accept, which returns the consent', (
      tester,
    ) async {
      final results = <Object?>[];
      await pumpConsent(tester, proposalForPedro, results: results);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(acceptButton(tester).onPressed, isNotNull);
      await tester.tap(find.byType(VanepPrimaryButton));
      await tester.pumpAndSettle();

      expect(results, [const ChildDataConsent.granted()]);
    });

    testWidgets('going back closes without a consent', (tester) async {
      final results = <Object?>[];
      await pumpConsent(tester, proposalForPedro, results: results);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(results, [null]);
      expect(find.text('Aceitar proposta'), findsNothing);
    });
  });

  group('the rejection sheets', () {
    Future<List<Object?>> pumpRejection(
      WidgetTester tester,
      AcceptRejection rejection, {
      Proposal? proposal,
    }) async {
      final results = <Object?>[];
      await tester.pumpWidget(
        localizedHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await showAcceptRejectionSheet(
                  context,
                  rejection: rejection,
                  proposal: proposal ?? proposalForPedro,
                ),
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      return results;
    }

    Future<void> expectAction(
      WidgetTester tester,
      AcceptRejection rejection, {
      required String title,
      required String message,
      required String secondary,
      required String primary,
      required AcceptRejectionAction action,
      Proposal? proposal,
    }) async {
      final results = await pumpRejection(
        tester,
        rejection,
        proposal: proposal,
      );

      expect(find.text(title), findsOneWidget);
      expect(find.text(message), findsOneWidget);
      expect(find.text(secondary), findsOneWidget);
      await tester.tap(find.text(primary));
      await tester.pumpAndSettle();

      expect(results, [action]);
    }

    testWidgets('a taken slot of one child names the child', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.slotTaken,
        title: 'Horário já contratado',
        message:
            'Pedro já possui contrato assinado em um dos dias e trechos desta '
            'proposta. Solicite ao motorista uma nova versão sem esses '
            'horários.',
        secondary: 'Fechar',
        primary: 'Pedir ajuste',
        action: AcceptRejectionAction.askAdjustment,
      );
    });

    testWidgets('a taken slot of siblings speaks of one of the students', (
      tester,
    ) async {
      await pumpRejection(
        tester,
        AcceptRejection.slotTaken,
        proposal: testVersion2,
      );

      expect(
        find.textContaining('Um dos alunos já possui contrato assinado'),
        findsOneWidget,
      );
    });

    testWidgets('an outdated proposal asks for a new version', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.stale,
        title: 'Proposta desatualizada',
        message:
            'Houve alterações desde o envio, como escola, endereço ou dias de '
            'Pedro, ou a van oferecida. Solicite uma nova versão ao motorista.',
        secondary: 'Fechar',
        primary: 'Pedir ajuste',
        action: AcceptRejectionAction.askAdjustment,
      );
    });

    testWidgets('an expired proposal says when it ended', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.expired,
        title: 'Proposta expirada',
        message:
            'A validade terminou em 21/10. O pedido permanece aberto por mais '
            '3 dias para o envio de uma nova versão.',
        secondary: 'Fechar',
        primary: 'Abrir conversa',
        action: AcceptRejectionAction.openChat,
      );
    });

    testWidgets('a missing address offers to add it', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.clientAddressRequired,
        title: 'Endereço obrigatório',
        message:
            'O contrato identifica as partes pelo endereço. Cadastre o seu '
            'para concluir o aceite.',
        secondary: 'Agora não',
        primary: 'Cadastrar',
        action: AcceptRejectionAction.openPersonalAddress,
      );
    });

    testWidgets('a driver updating documents says until when', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.driverPending,
        title: 'Aceite indisponível',
        message:
            'O motorista está regularizando a documentação. O aceite será '
            'liberado após a aprovação da Vanep. Se isso não ocorrer até '
            '21/10, a proposta expira.',
        secondary: 'Fechar',
        primary: 'Abrir conversa',
        action: AcceptRejectionAction.openChat,
      );
    });

    testWidgets('closing returns no action', (tester) async {
      final results = await pumpRejection(tester, AcceptRejection.expired);

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });
  });
}
