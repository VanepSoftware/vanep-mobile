import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_scroll_behavior.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';

const scrollableKey = Key('scrollable');
const firstItemKey = Key('first-item');
const lastItemKey = Key('last-item');

Widget scrollTestApp(Widget body) => MaterialApp(
  theme: VanepTheme.light(),
  scrollBehavior: const VanepScrollBehavior(),
  home: Scaffold(body: body),
);

Widget scrollTestList({Axis axis = Axis.vertical}) => ListView(
  key: scrollableKey,
  scrollDirection: axis,
  children: [
    for (var index = 0; index < 20; index++)
      SizedBox(
        key: switch (index) {
          0 => firstItemKey,
          19 => lastItemKey,
          _ => null,
        },
        width: 100,
        height: 100,
        child: Text('$index'),
      ),
  ],
);

void main() {
  final android = TargetPlatformVariant.only(TargetPlatform.android);
  final iOS = TargetPlatformVariant.only(TargetPlatform.iOS);

  final scrollables = <String, (Widget, Offset)>{
    'vertical list': (scrollTestList(), const Offset(0, -300)),
    'horizontal list': (
      scrollTestList(axis: Axis.horizontal),
      const Offset(-300, 0),
    ),
    'page view': (
      PageView(key: scrollableKey, children: const [Text('only page')]),
      const Offset(-300, 0),
    ),
    'single child scroll view': (
      const SingleChildScrollView(
        key: scrollableKey,
        child: SizedBox(height: 2000, width: 100),
      ),
      const Offset(0, -300),
    ),
  };

  for (final MapEntry(key: name, value: (scrollable, overscroll))
      in scrollables.entries) {
    testWidgets('$name has no overscroll indicator on Android', (tester) async {
      await tester.pumpWidget(scrollTestApp(scrollable));
      await tester.drag(find.byKey(scrollableKey), overscroll * 10);
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(scrollableKey)),
      );
      await gesture.moveBy(overscroll);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(StretchingOverscrollIndicator), findsNothing);
      expect(find.byType(GlowingOverscrollIndicator), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: android);
  }

  testWidgets('the last item stays still when dragged past the end', (
    tester,
  ) async {
    await tester.pumpWidget(scrollTestApp(scrollTestList()));
    await tester.drag(find.byKey(scrollableKey), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    expect(position.pixels, position.maxScrollExtent);
    final restingRect = tester.getRect(find.byKey(lastItemKey));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(scrollableKey)),
    );
    await gesture.moveBy(const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getRect(find.byKey(lastItemKey)), restingRect);
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: android);

  testWidgets('the first item stays still when dragged past the start', (
    tester,
  ) async {
    await tester.pumpWidget(scrollTestApp(scrollTestList()));
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final restingRect = tester.getRect(find.byKey(firstItemKey));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(scrollableKey)),
    );
    await gesture.moveBy(const Offset(0, 300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(position.pixels, 0);
    expect(tester.getRect(find.byKey(firstItemKey)), restingRect);
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: android);

  testWidgets('pull to refresh still triggers', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      scrollTestApp(
        RefreshIndicator(
          onRefresh: () async => refreshes++,
          child: scrollTestList(),
        ),
      ),
    );

    await tester.fling(find.byKey(scrollableKey), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('iOS keeps the bouncing physics', (tester) async {
    await tester.pumpWidget(scrollTestApp(scrollTestList()));

    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(scrollableKey)),
    );
    await gesture.moveBy(const Offset(0, 100));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();

    expect(position.pixels, lessThan(0));
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: iOS);
}
