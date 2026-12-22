import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_count_badge.dart';
import 'package:vanep_mobile/core/ui/vanep_tabs.dart';

void main() {
  testWidgets('shows the counts and selects a tab', (tester) async {
    final selected = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VanepTabs<String>(
            tabs: const [
              VanepTab(value: 'all', label: 'Todos', count: 28),
              VanepTab(
                value: 'pending',
                label: 'Pendentes',
                count: 4,
                highlightsCount: true,
              ),
            ],
            selected: 'all',
            onSelected: selected.add,
          ),
        ),
      ),
    );

    expect(find.text('28'), findsOneWidget);
    expect(find.widgetWithText(VanepCountBadge, '4'), findsOneWidget);
    await tester.tap(find.text('Pendentes'));
    expect(selected, ['pending']);
  });
}
