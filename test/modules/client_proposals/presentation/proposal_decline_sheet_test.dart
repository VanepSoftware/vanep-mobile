import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_decline_reason.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_decline_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';

import '../../../core/ui/localized_harness.dart';
import '../client_proposals_fixtures.dart';
import '../client_proposals_mocks.dart';

void main() {
  late MockProposalDeclineCubit cubit;

  setUp(() {
    cubit = MockProposalDeclineCubit();
    when(cubit.send).thenAnswer((_) async {});
  });

  Future<void> pumpSheet(
    WidgetTester tester,
    ProposalDeclineState state,
  ) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      cubit,
      const Stream<ProposalDeclineState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: BlocProvider<ProposalDeclineCubit>.value(
            value: cubit,
            child: const ProposalDeclineSheet(),
          ),
        ),
      ),
    );
  }

  testWidgets('shows the reasons and what declining does', (tester) async {
    await pumpSheet(tester, const ProposalDeclineState());

    expect(find.text('Recusar proposta'), findsOneWidget);
    expect(find.text('Voltar'), findsOneWidget);
    expect(find.text('Recusar'), findsOneWidget);
    for (final reason in [
      'Valor acima do esperado',
      'Horários não atendem',
      'Escolhi outra van',
      'Não preciso mais do transporte',
      'Outro motivo',
    ]) {
      expect(find.text(reason), findsOneWidget);
    }
    expect(
      find.text('A negociação com o motorista é encerrada.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Escolhi outra van'));

    verify(() => cubit.selectReason(ProposalDeclineReason.choseAnotherDriver))
        .called(1);
  });

  testWidgets('declining waits for a reason', (tester) async {
    await pumpSheet(tester, const ProposalDeclineState());

    await tester.tap(find.text('Recusar'));

    verifyNever(cubit.send);
  });

  testWidgets('the message takes 500 characters', (tester) async {
    await pumpSheet(
      tester,
      const ProposalDeclineState(
        reason: ProposalDeclineReason.choseAnotherDriver,
      ),
    );

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.maxLength, 500);

    await tester.enterText(find.byType(TextField), 'Obrigada, Carlos.');
    verify(() => cubit.changeNote('Obrigada, Carlos.')).called(1);
  });

  testWidgets('declines with a reason, without a second question', (
    tester,
  ) async {
    await pumpSheet(
      tester,
      const ProposalDeclineState(
        reason: ProposalDeclineReason.choseAnotherDriver,
      ),
    );

    await tester.tap(find.text('Recusar'));

    verify(cubit.send).called(1);
  });

  Future<List<bool?>> openSheet(
    WidgetTester tester,
    Stream<ProposalDeclineState> changes, {
    ProposalDeclineState initialState = const ProposalDeclineState(),
  }) async {
    final outcomes = <bool?>[];
    whenListen(cubit, changes, initialState: initialState);
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => outcomes.add(
                await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BlocProvider<ProposalDeclineCubit>.value(
                    value: cubit,
                    child: const ProposalDeclineSheet(),
                  ),
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return outcomes;
  }

  testWidgets('the sheet cannot be left while declining', (tester) async {
    await openSheet(
      tester,
      const Stream.empty(),
      initialState: const ProposalDeclineState(
        reason: ProposalDeclineReason.other,
        isSending: true,
      ),
    );

    await tester.tap(find.text('Voltar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(20, 5));
    await tester.pump(const Duration(seconds: 1));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(ProposalDeclineSheet), findsOneWidget);
  });

  testWidgets('a declined proposal closes the sheet to be read again', (
    tester,
  ) async {
    final changes = StreamController<ProposalDeclineState>();
    addTearDown(changes.close);
    final outcomes = await openSheet(tester, changes.stream);

    changes.add(ProposalDeclineState(declinedProposal: testVersion2));
    await tester.pumpAndSettle();

    expect(outcomes, [true]);
  });

  testWidgets('a negotiation changed on the other side closes it too', (
    tester,
  ) async {
    final changes = StreamController<ProposalDeclineState>();
    addTearDown(changes.close);
    final outcomes = await openSheet(tester, changes.stream);

    changes.add(
      const ProposalDeclineState(
        failure: NegotiationConflictFailure(detail: 'Chegou a versão 3.'),
      ),
    );
    await tester.pumpAndSettle();

    expect(outcomes, [true]);
    expect(find.text('Chegou a versão 3.'), findsOneWidget);
  });

  testWidgets('a network failure keeps the sheet open', (tester) async {
    final changes = StreamController<ProposalDeclineState>();
    addTearDown(changes.close);
    final outcomes = await openSheet(tester, changes.stream);

    changes.add(
      const ProposalDeclineState(failure: NegotiationNetworkFailure()),
    );
    await tester.pumpAndSettle();

    expect(outcomes, isEmpty);
    expect(find.byType(ProposalDeclineSheet), findsOneWidget);
  });
}
