import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_scroll_behavior.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';

const _scrollableKey = Key('scrollable');
const _lastItemKey = Key('last-item');

Widget _app(Widget body) => MaterialApp(
  theme: VanepTheme.light(),
  scrollBehavior: const VanepScrollBehavior(),
  home: Scaffold(body: body),
);

Widget _list({Axis axis = Axis.vertical}) => ListView(
  key: _scrollableKey,
  scrollDirection: axis,
  children: [
    for (var index = 0; index < 20; index++)
      SizedBox(
        key: index == 19 ? _lastItemKey : null,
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
    'vertical list': (_list(), const Offset(0, -300)),
    'horizontal list': (_list(axis: Axis.horizontal), const Offset(-300, 0)),
    'page view': (
      PageView(key: _scrollableKey, children: const [Text('only page')]),
      const Offset(-300, 0),
    ),
    'single child scroll view': (
      const SingleChildScrollView(
        key: _scrollableKey,
        child: SizedBox(height: 2000, width: 100),
      ),
      const Offset(0, -300),
    ),
  };

  for (final MapEntry(key: name, value: (scrollable, overscroll))
      in scrollables.entries) {
    testWidgets('$name has no overscroll indicator on Android', (tester) async {
      await tester.pumpWidget(_app(scrollable));
      await tester.drag(find.byKey(_scrollableKey), overscroll * 10);
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(_scrollableKey)),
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
    await tester.pumpWidget(_app(_list()));
    await tester.drag(find.byKey(_scrollableKey), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final restingRect = tester.getRect(find.byKey(_lastItemKey));

    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_scrollableKey)),
    );
    await gesture.moveBy(const Offset(0, -300));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.getRect(find.byKey(_lastItemKey)), restingRect);
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: android);

  testWidgets('pull to refresh still triggers', (tester) async {
    var refreshes = 0;
    await tester.pumpWidget(
      _app(
        RefreshIndicator(onRefresh: () async => refreshes++, child: _list()),
      ),
    );

    await tester.fling(find.byKey(_scrollableKey), const Offset(0, 300), 1000);
    await tester.pumpAndSettle();

    expect(refreshes, 1);
  }, variant: TargetPlatformVariant.mobile());

  testWidgets('iOS keeps the bouncing physics', (tester) async {
    await tester.pumpWidget(_app(_list()));

    final position = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(_scrollableKey)),
    );
    await gesture.moveBy(const Offset(0, 100));
    await gesture.moveBy(const Offset(0, 100));
    await tester.pump();

    expect(position.pixels, lessThan(0));
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: iOS);
}
