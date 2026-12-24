import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_now_builder.dart';

import 'localized_host.dart';

void main() {
  testWidgets('rebuilds when the minute turns, not before', (tester) async {
    var now = DateTime(2026, 10, 7, 6, 39, 30);
    await tester.pumpWidget(
      localizedHost(
        VanepNowBuilder(
          clock: () => now,
          builder: (_, now) => Text('${now.hour}:${now.minute}'),
        ),
      ),
    );

    now = DateTime(2026, 10, 7, 6, 39, 59);
    await tester.pump(const Duration(seconds: 29));
    expect(find.text('6:39'), findsOneWidget);

    now = DateTime(2026, 10, 7, 6, 40);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('6:40'), findsOneWidget);

    now = DateTime(2026, 10, 7, 6, 41);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('6:41'), findsOneWidget);
  });

  testWidgets('coming back to the app shows the time it is now', (
    tester,
  ) async {
    var now = DateTime(2026, 10, 7, 6, 30);
    await tester.pumpWidget(
      localizedHost(
        VanepNowBuilder(
          clock: () => now,
          builder: (_, now) => Text('${now.hour}:${now.minute}'),
        ),
      ),
    );

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = DateTime(2026, 10, 7, 12, 0, 50);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.text('12:0'), findsOneWidget);

    now = DateTime(2026, 10, 7, 12, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('12:1'), findsOneWidget);
  });
}
