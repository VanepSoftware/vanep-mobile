import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_sheet.dart';

import 'localized_harness.dart';

void main() {
  late List<bool> answers;

  Future<void> openSheet(WidgetTester tester) async {
    answers = [];
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => answers.add(
                await showVanepNoticeSheet(
                  context: context,
                  illustration: VanepIllustrationAsset.scheduleTaken,
                  title: 'Horário já contratado',
                  text: 'Peça uma versão sem ele.',
                  actionLabel: 'Pedir ajuste',
                  dismissLabel: 'Agora não',
                ),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  testWidgets('answers whether the person took the action', (tester) async {
    await openSheet(tester);
    expect(find.text('Horário já contratado'), findsOneWidget);
    expect(find.text('Peça uma versão sem ele.'), findsOneWidget);
    await tester.tap(find.text('Pedir ajuste'));
    await tester.pumpAndSettle();
    expect(answers, [true]);

    await openSheet(tester);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(answers, [false]);
  });

  testWidgets('closing the sheet is the same as not now', (tester) async {
    await openSheet(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(answers, [false]);
  });
}
