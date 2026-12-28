import 'package:material_ui/material_ui.dart';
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
      WidgetTester tester, {
      List<Object?>? results,
    }) async {
      final answers = results ?? <Object?>[];
      await tester.pumpWidget(
        localizedHarness(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  answers.add(await showAcceptConsentSheet(context)),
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

    testWidgets('opens unchecked with accept disabled', (tester) async {
      await pumpConsent(tester);

      expect(find.text('Aceitar a proposta?'), findsOneWidget);
      expect(
        find.text('Autorizo o compartilhamento de dados com o motorista'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Nome, escola e endereço, exclusivamente para a '
          'prestação do serviço (LGPD).',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      expect(acceptButton(tester).onPressed, isNull);
    });

    testWidgets('checking the box enables accept, which returns the consent', (
      tester,
    ) async {
      final results = <Object?>[];
      await pumpConsent(tester, results: results);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(acceptButton(tester).onPressed, isNotNull);
      await tester.tap(find.byType(VanepPrimaryButton));
      await tester.pumpAndSettle();

      expect(results, [const ChildDataConsent.granted()]);
    });

    testWidgets('going back closes without a consent', (tester) async {
      final results = <Object?>[];
      await pumpConsent(tester, results: results);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(results, [null]);
      expect(find.text('Aceitar a proposta?'), findsNothing);
    });
  });

  group('the rejection sheets', () {
    Future<List<Object?>> pumpRejection(
      WidgetTester tester,
      AcceptRejection rejection, {
      Proposal? proposal,
      bool canChat = true,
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
                  canChat: canChat,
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
      required String primary,
      required AcceptRejectionAction action,
      String secondary = 'Agora não',
    }) async {
      final results = await pumpRejection(tester, rejection);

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
        message: 'Pedro já tem van em um desses dias. Peça uma versão sem ele.',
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

      expect(find.textContaining('Um dos alunos já tem van'), findsOneWidget);
    });

    testWidgets('an outdated proposal asks for a new version', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.stale,
        title: 'Proposta desatualizada',
        message:
            'A escola, o endereço ou os dias mudaram no cadastro de Pedro '
            'depois do envio.',
        primary: 'Pedir nova versão',
        action: AcceptRejectionAction.askAdjustment,
      );
    });

    testWidgets('an expired proposal says when it ended', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.expired,
        title: 'A proposta venceu',
        message: 'Ela valia até 21/10. O motorista já pode mandar outra.',
        primary: 'Buscar outro motorista',
        secondary: 'Conversar',
        action: AcceptRejectionAction.searchDriver,
      );
    });

    testWidgets('an expired proposal also offers to talk', (tester) async {
      final results = await pumpRejection(tester, AcceptRejection.expired);

      expect(find.text('Agora não'), findsNothing);
      await tester.tap(find.text('Conversar'));
      await tester.pumpAndSettle();

      expect(results, [AcceptRejectionAction.openChat]);
    });

    testWidgets('a missing address offers to add it', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.clientAddressRequired,
        title: 'Falta o seu endereço',
        message:
            'Necessário para geração do contrato. Leva um minuto para '
            'completar.',
        primary: 'Completar endereço',
        action: AcceptRejectionAction.openPersonalAddress,
      );
    });

    testWidgets('a driver updating documents offers to talk', (tester) async {
      await expectAction(
        tester,
        AcceptRejection.driverPending,
        title: 'Motorista está regularizando documentos',
        message:
            'A proposta poderá ser aceita assim que a regularização for '
            'concluída.',
        primary: 'Conversar',
        action: AcceptRejectionAction.openChat,
      );
    });

    testWidgets('closing returns no action', (tester) async {
      for (final rejection in [
        AcceptRejection.stale,
        AcceptRejection.expired,
      ]) {
        final results = await pumpRejection(tester, rejection, canChat: false);

        await tester.tap(find.text('Agora não'));
        await tester.pumpAndSettle();

        expect(results, [null]);
      }
    });

    testWidgets('dismissing the expired one does not open the chat', (
      tester,
    ) async {
      final results = await pumpRejection(tester, AcceptRejection.expired);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(results, [null]);
    });
  });
}
