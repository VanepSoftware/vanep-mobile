import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_auto_refresh.dart';

void main() {
  late StreamController<void> changes;
  late int refreshes;

  setUp(() {
    changes = StreamController<void>.broadcast();
    refreshes = 0;
  });

  tearDown(() => changes.close());

  Future<NavigatorState> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [pageRouteObserver],
        home: VanepAutoRefresh(
          changes: changes.stream,
          onRefresh: (_) => refreshes++,
          child: const Text('lista'),
        ),
      ),
    );
    return tester.state<NavigatorState>(find.byType(Navigator));
  }

  Route<void> page(String text) =>
      MaterialPageRoute<void>(builder: (_) => Text(text));

  testWidgets('does not read again when it first opens', (tester) async {
    await pumpScreen(tester);

    expect(refreshes, 0);
  });

  testWidgets('reads again when something changed elsewhere', (tester) async {
    await pumpScreen(tester);

    changes.add(null);
    await tester.pump();

    expect(refreshes, 1);
  });

  testWidgets('reads again only on the way back, even when the page opened on '
      'top was replaced by another', (tester) async {
    final navigator = await pumpScreen(tester);

    unawaited(navigator.push(page('proposta')));
    await tester.pumpAndSettle();
    unawaited(navigator.pushReplacement(page('contrato')));
    await tester.pumpAndSettle();
    expect(refreshes, 0);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('a covered screen waits for the way back', (tester) async {
    final navigator = await pumpScreen(tester);
    unawaited(navigator.push(page('proposta')));
    await tester.pumpAndSettle();

    changes.add(null);
    await tester.pump();
    expect(refreshes, 0);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('a sheet does not count as another screen', (tester) async {
    final navigator = await pumpScreen(tester);
    unawaited(
      showModalBottomSheet<void>(
        context: navigator.context,
        builder: (_) => const Text('folha'),
      ),
    );
    await tester.pumpAndSettle();

    changes.add(null);
    await tester.pump();
    expect(refreshes, 1);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('stops listening once it is gone', (tester) async {
    await pumpScreen(tester);
    await tester.pumpWidget(const SizedBox());

    expect(changes.hasListener, isFalse);
  });
}
