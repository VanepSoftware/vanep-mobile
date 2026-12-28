import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';

import 'localized_host.dart';

void main() {
  const names = ['Van', 'Viagem', 'Pagamento'];

  Widget buildDeck({List<String> names = names}) {
    return localizedHost(
      SizedBox(
        width: 350,
        child: VanepCardDeck(
          cards: [
            for (final name in names)
              ColoredBox(color: Colors.white, child: Text(name)),
          ],
        ),
      ),
    );
  }

  Future<void> swipe(WidgetTester tester, double distance) async {
    await tester.drag(find.byType(VanepCardDeck), Offset(distance, 0));
    await tester.pumpAndSettle();
  }

  String positionOf(WidgetTester tester) =>
      tester.getSemantics(find.byType(VanepDeckIndicator)).value;

  testWidgets('swiping turns one card at a time and comes back to the first', (
    tester,
  ) async {
    await tester.pumpWidget(buildDeck());
    expect(find.text('Van'), findsOneWidget);
    expect(find.text('Viagem'), findsNothing);

    await swipe(tester, -250);
    expect(find.text('Van'), findsNothing);
    expect(find.text('Viagem'), findsOneWidget);

    await swipe(tester, -250);
    expect(find.text('Pagamento'), findsOneWidget);
    expect(positionOf(tester), '3 de 3');

    await swipe(tester, -250);
    expect(find.text('Van'), findsOneWidget);
    expect(find.text('Pagamento'), findsNothing);
    expect(positionOf(tester), '1 de 3');
  });

  testWidgets('swiping back from the first card shows the last one', (
    tester,
  ) async {
    await tester.pumpWidget(buildDeck());

    await swipe(tester, 250);
    expect(find.text('Pagamento'), findsOneWidget);
    expect(find.text('Van'), findsNothing);
    expect(positionOf(tester), '3 de 3');

    await swipe(tester, 250);
    expect(find.text('Viagem'), findsOneWidget);
  });

  testWidgets('two cards take turns in both directions', (tester) async {
    await tester.pumpWidget(buildDeck(names: ['Van', 'Viagem']));

    await swipe(tester, -250);
    await swipe(tester, -250);
    expect(find.text('Van'), findsOneWidget);

    await swipe(tester, 250);
    expect(find.text('Viagem'), findsOneWidget);
  });

  test('the first dot is next to the last one', () {
    expect(deckRingDistance(0, 2.75, 3), 0.25);
    expect(deckRingDistance(2, 2.75, 3), 0.75);
    expect(deckRingDistance(2, -0.25, 3), 0.75);
    expect(deckRingDistance(1, 1, 3), 0);
  });

  testWidgets('a short drag goes back and a quick one turns', (tester) async {
    await tester.pumpWidget(buildDeck());

    await swipe(tester, -80);
    expect(find.text('Van'), findsOneWidget);

    await tester.fling(find.byType(VanepCardDeck), const Offset(-80, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text('Viagem'), findsOneWidget);
  });

  testWidgets('a screen reader hears the position and turns the cards', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(buildDeck());
    expect(positionOf(tester), '1 de 3');

    tester.semantics.performAction(
      find.semantics.byValue('1 de 3'),
      SemanticsAction.increase,
    );
    await tester.pumpAndSettle();
    expect(positionOf(tester), '2 de 3');
    expect(find.text('Viagem'), findsOneWidget);

    tester.semantics.performAction(
      find.semantics.byValue('2 de 3'),
      SemanticsAction.decrease,
    );
    await tester.pumpAndSettle();
    expect(positionOf(tester), '1 de 3');

    tester.semantics.performAction(
      find.semantics.byValue('1 de 3'),
      SemanticsAction.decrease,
    );
    await tester.pumpAndSettle();
    expect(positionOf(tester), '3 de 3');
    semantics.dispose();
  });

  testWidgets('a single card takes the whole width without a position', (
    tester,
  ) async {
    await tester.pumpWidget(buildDeck(names: ['Primeira viagem']));

    expect(find.byType(VanepDeckIndicator), findsNothing);
    expect(find.byType(VanepDeckLayer), findsNothing);
    expect(
      tester.getSize(find.byType(ColoredBox).last),
      const Size(350, vanepDeckCardHeight),
    );
  });

  testWidgets('losing cards keeps the deck on one that exists', (tester) async {
    await tester.pumpWidget(buildDeck());
    await swipe(tester, 250);
    expect(find.text('Pagamento'), findsOneWidget);

    await tester.pumpWidget(buildDeck(names: ['Van', 'Viagem']));

    expect(find.text('Viagem'), findsOneWidget);
  });

  testWidgets('the cards grow with the text up to a limit and never shrink', (
    tester,
  ) async {
    Future<double> heightAt(double scale) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Builder(builder: (_) => buildDeck(names: ['Van'])),
        ),
      );
      return tester.getSize(find.byType(ColoredBox).last).height;
    }

    expect(await heightAt(0.8), vanepDeckCardHeight);
    expect(await heightAt(1.2), closeTo(vanepDeckCardHeight * 1.2, 0.5));
    expect(
      await heightAt(3),
      closeTo(vanepDeckCardHeight * vanepDeckMaxTextScale, 0.5),
    );
  });
}
