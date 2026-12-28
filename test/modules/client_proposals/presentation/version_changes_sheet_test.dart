import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/version_changes_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';

import '../../../core/ui/localized_harness.dart';
import '../../negotiations/negotiations_fixtures.dart';

const nbsp = '\u00a0';

void main() {
  Future<void> openChanges(
    WidgetTester tester, {
    required Proposal previous,
    required Proposal current,
  }) async {
    tester.view.physicalSize = const Size(430, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showVersionChangesSheet(
              context,
              previous: previous,
              current: current,
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
  }

  TestProposal versionOf(
    int version, {
    int installmentAmountCents = 30000,
    int totalAmountCents = 360000,
    int dueDay = 10,
    int? enrollmentFeeCents,
    ClockTime homebound = const ClockTime(hour: 18, minute: 0),
  }) {
    return TestProposal(
      token: 'proposal-$version',
      version: version,
      installmentAmountCents: installmentAmountCents,
      totalAmountCents: totalAmountCents,
      dueDay: dueDay,
      enrollmentFeeCents: enrollmentFeeCents,
      items: [
        TestProposalItem(
          dependentToken: 'dep-ana',
          dependentFirstName: 'Ana',
          slots: [
            TestScheduleSlot(
              weekday: Weekday.friday,
              leg: RouteLeg.homebound,
              pickupTime: homebound,
            ),
          ],
        ),
        TestProposalItem(
          dependentToken: 'dep-pedro',
          dependentFirstName: 'Pedro',
          slots: [
            const TestScheduleSlot(
              weekday: Weekday.friday,
              leg: RouteLeg.homebound,
              pickupTime: ClockTime(hour: 18, minute: 0),
            ),
          ],
        ),
      ],
    );
  }

  testWidgets('a lower price says how much less in the month and in all', (
    tester,
  ) async {
    await openChanges(
      tester,
      previous: versionOf(
        1,
        installmentAmountCents: 34000,
        totalAmountCents: 408000,
        enrollmentFeeCents: 30000,
      ),
      current: versionOf(2, enrollmentFeeCents: 30000),
    );

    expect(find.text('O que mudou'), findsOneWidget);
    expect(find.text('Versão 1'), findsOneWidget);
    expect(find.text('R\$${nbsp}340'), findsOneWidget);
    expect(find.text('Versão 2'), findsOneWidget);
    expect(find.text('R\$${nbsp}300'), findsOneWidget);
    expect(find.text('Por mês'), findsOneWidget);
    expect(find.text('R\$${nbsp}40 a menos'), findsOneWidget);
    expect(find.text('No contrato todo'), findsOneWidget);
    expect(find.text('R\$${nbsp}480 a menos'), findsOneWidget);
    expect(
      find.text(
        'Período, vencimento, taxa, reajuste e cancelamento continuam iguais.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();

    expect(find.text('O que mudou'), findsNothing);
  });

  testWidgets('a changed condition shows the old value and leaves the note', (
    tester,
  ) async {
    await openChanges(
      tester,
      previous: versionOf(1),
      current: versionOf(
        2,
        installmentAmountCents: 31000,
        totalAmountCents: 372000,
        dueDay: 5,
      ),
    );

    expect(find.text('R\$${nbsp}10 a mais'), findsOneWidget);
    expect(find.text('Todo dia 5'), findsOneWidget);
    expect(find.text('antes Todo dia 10'), findsOneWidget);
    expect(
      find.text('Período, reajuste e cancelamento continuam iguais.'),
      findsOneWidget,
    );
  });

  testWidgets('a new time of one sibling says whose it is', (tester) async {
    await openChanges(
      tester,
      previous: versionOf(1),
      current: versionOf(2, homebound: const ClockTime(hour: 17, minute: 30)),
    );

    expect(find.text('Ana · Volta · Sex'), findsOneWidget);
    expect(find.text('17:30'), findsOneWidget);
    expect(find.text('antes 18:00'), findsOneWidget);
    expect(find.text('Por mês'), findsNothing);
  });

  testWidgets('versions without changes say so', (tester) async {
    await openChanges(tester, previous: versionOf(1), current: versionOf(2));

    expect(find.text('Nada mudou entre as duas versões.'), findsOneWidget);
    expect(find.textContaining('continuam iguais'), findsNothing);
  });
}
