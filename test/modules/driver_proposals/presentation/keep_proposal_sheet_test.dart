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

  Future<void> pumpSheet(WidgetTester tester, {required DateTime now}) {
    return tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: BlocProvider<KeepProposalCubit>(
            create: (_) => KeepProposalCubit(
              proposalToken: 'proposal-v1',
              keepProposal: keepProposal,
              sendMessage: MockSendConversationMessage(),
            ),
            child: KeepProposalSheet(
              proposal: TestProposal(validUntil: DateTime(2026, 10, 10, 12)),
              clock: () => now,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('shows what is being kept', (tester) async {
    await pumpSheet(tester, now: DateTime(2026, 10, 5));

    expect(find.text('Manter a versão 1?'), findsOneWidget);
    expect(find.text('até 10/10'), findsOneWidget);
    expect(find.textContaining('+24h', findRichText: true), findsNothing);
    expect(find.text('0/300'), findsOneWidget);
    expect(find.text('Manter proposta'), findsOneWidget);
  });

  testWidgets('a failure shows inside the sheet', (tester) async {
    when(() => keepProposal('proposal-v1'))
        .thenAnswer((_) async => const Err(NegotiationNetworkFailure()));
    await pumpSheet(tester, now: DateTime(2026, 10, 5));

    await tester.tap(find.text('Manter proposta'));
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

    expect(find.textContaining('+24h', findRichText: true), findsOneWidget);
  });
}
