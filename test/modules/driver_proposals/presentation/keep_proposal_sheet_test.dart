import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/keep_proposal_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../../../core/ui/localized_harness.dart';
import '../../conversations/conversations_mocks.dart';
import '../../negotiations/negotiations_fixtures.dart';
import '../driver_proposals_mocks.dart';

void main() {
  final keepProposal = MockKeepProposal();

  Future<void> pumpSheet(
    WidgetTester tester, {
    required DateTime now,
    String? conversationToken,
  }) {
    return tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: BlocProvider<KeepProposalCubit>(
            create: (_) => KeepProposalCubit(
              proposalToken: 'proposal-v1',
              conversationToken: conversationToken,
              keepProposal: keepProposal,
              sendMessage: MockSendConversationMessage(),
            ),
            child: KeepProposalSheet(
              proposal: TestProposal(validUntil: DateTime(2026, 10, 10, 12)),
              keepLabel: 'Manter R\$ 340',
              clock: () => now,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('asks with what is kept and until when', (tester) async {
    await pumpSheet(
      tester,
      now: DateTime(2026, 10, 5),
      conversationToken: 'conversation-1',
    );

    expect(find.text('Manter R\$ 340?'), findsOneWidget);
    expect(find.text('A família tem até 10/10 para aceitar.'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('without a conversation there is no message to write', (
    tester,
  ) async {
    await pumpSheet(tester, now: DateTime(2026, 10, 5));

    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a failure shows inside the sheet', (tester) async {
    when(() => keepProposal('proposal-v1'))
        .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));
    await pumpSheet(tester, now: DateTime(2026, 10, 5));

    await tester.tap(find.text('Manter'));
    await tester.pumpAndSettle();

    final message = find.descendant(
      of: find.byType(KeepProposalSheet),
      matching: find.textContaining('conex'),
    );
    expect(message, findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('under a day left it announces the extra time', (tester) async {
    await pumpSheet(tester, now: DateTime(2026, 10, 10));

    expect(
      find.text('A família ganha mais 24 horas: até 11/10, às 00:00.'),
      findsOneWidget,
    );
  });
}
