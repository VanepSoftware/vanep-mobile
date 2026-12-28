import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';

void main() {
  testWidgets('the bar stays above the keyboard', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: VanepTheme.light(),
        home: const Scaffold(
          bottomNavigationBar: VanepBottomBar(child: Text('Continuar')),
        ),
      ),
    );
    expect(tester.getBottomLeft(find.text('Continuar')).dy, 844 - 12);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    expect(tester.getBottomLeft(find.text('Continuar')).dy, 844 - 300 - 12);
  });
}
