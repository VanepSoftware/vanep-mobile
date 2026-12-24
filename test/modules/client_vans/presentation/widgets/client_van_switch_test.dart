import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_selector.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_switch_sheet.dart';

import '../../fixtures/client_vans_fixture.dart';
import '../../support/client_vans_harness.dart';

void main() {
  group('selector', () {
    Future<void> pumpSelector(
      WidgetTester tester, {
      bool anotherVanNeedsYou = false,
      VoidCallback? onTap,
    }) {
      return tester.pumpWidget(
        clientVansApp(
          Scaffold(
            body: ClientVanSelector(
              van: testClientVan,
              anotherVanNeedsYou: anotherVanNeedsYou,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      );
    }

    testWidgets('shows whose van it is and who goes in it', (tester) async {
      var taps = 0;
      await pumpSelector(tester, onTap: () => taps++);

      expect(find.text('Van de Carlos'), findsOneWidget);
      expect(find.text('Ana e Pedro'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.unfold_more_rounded));
      expect(taps, 1);
    });

    testWidgets('a pending van elsewhere is also said to a screen reader', (
      tester,
    ) async {
      await pumpSelector(tester);
      expect(
        find.bySemanticsLabel('Van de Carlos. Escolher outra van.'),
        findsOneWidget,
      );

      await pumpSelector(tester, anotherVanNeedsYou: true);
      expect(
        find.bySemanticsLabel(
          'Van de Carlos. Escolher outra van. Outra van precisa de você.',
        ),
        findsOneWidget,
      );
    });
  });

  group('sheet', () {
    ClientVanChoice? choice;

    Future<void> openSheet(
      WidgetTester tester,
      List<ClientVan> vans, {
      required String selected,
    }) async {
      useTestScreen(tester);
      choice = null;
      await tester.pumpWidget(
        clientVansApp(
          Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => choice = await showClientVanSwitchSheet(
                  context,
                  vans: vans,
                  selectedVanToken: selected,
                  now: testVansNow,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('lists the vans with what is pending and picks one', (
      tester,
    ) async {
      await openSheet(tester, [
        testClientVan,
        testVanAwaitingYou(),
        testNegotiatingVan(),
      ], selected: testClientVan.token);

      expect(find.text('Suas vans'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(find.text('Falta assinar'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
      final badges = tester.widgetList<VanepIconBadge>(
        find.byType(VanepIconBadge),
      );
      expect(
        [for (final badge in badges) badge.tone],
        [
          VanepIconBadgeTone.tinted,
          VanepIconBadgeTone.neutral,
          VanepIconBadgeTone.neutral,
        ],
      );

      await tester.tap(find.text('Júlia'));
      await tester.pumpAndSettle();
      expect((choice! as ClientVanChosen).vanToken, 'link-2');
    });

    testWidgets('with a single van it still leads to another one', (
      tester,
    ) async {
      await openSheet(tester, [testClientVan], selected: testClientVan.token);

      expect(find.text('Sua van'), findsOneWidget);
      await tester.tap(
        find.widgetWithText(VanepPrimaryButton, 'Contratar nova van'),
      );
      await tester.pumpAndSettle();
      expect(choice, isA<AnotherVanRequested>());
    });
  });
}
