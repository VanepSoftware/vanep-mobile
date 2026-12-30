import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_upgrade_wall.dart';

import 'localized_harness.dart';

Future<void> _pump(
  WidgetTester tester, {
  required String installed,
  String? minAppVersion,
  Future<void> Function()? openPlayStore,
}) async {
  await tester.pumpWidget(
    localizedHarness(
      VanepUpgradeWall(
        minAppVersion: minAppVersion,
        installedVersion: installed,
        openPlayStore: openPlayStore,
        child: const Text('app'),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('mandatory (installed < minAppVersion)', () {
    testWidgets(
      'blocks when the store is unavailable and the minimum is higher',
      (tester) async {
        await _pump(
          tester,
          installed: '1.0.0',
          minAppVersion: '1.0.1',
        );

        expect(find.text('Atualização necessária'), findsOneWidget);
        expect(find.text('Atualizar agora'), findsOneWidget);
        expect(find.text('Depois'), findsNothing);
        expect(find.text('Ignorar'), findsNothing);
        expect(find.text('app'), findsOneWidget);
      },
    );

    testWidgets('cannot be dismissed by tapping outside', (tester) async {
      await _pump(tester, installed: '1.0.0', minAppVersion: '1.0.1');

      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();

      expect(find.text('Atualização necessária'), findsOneWidget);
    });

    testWidgets('cannot be dismissed with the back button', (tester) async {
      await _pump(tester, installed: '1.0.0', minAppVersion: '1.0.1');

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.text('Atualização necessária'), findsOneWidget);
    });

    testWidgets('Update now opens the Play Store', (tester) async {
      var opened = 0;
      await _pump(
        tester,
        installed: '1.0.0',
        minAppVersion: '1.0.1',
        openPlayStore: () async {
          opened += 1;
        },
      );

      await tester.tap(find.text('Atualizar agora'));
      await tester.pump();

      expect(opened, 1);
      expect(find.text('Atualização necessária'), findsOneWidget);
    });
  });

  group('not blocked', () {
    testWidgets('lets the app through when installed equals the minimum', (
      tester,
    ) async {
      await _pump(tester, installed: '1.0.1', minAppVersion: '1.0.1');

      expect(find.text('Atualização necessária'), findsNothing);
      expect(find.text('Atualização disponível'), findsNothing);
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('default 0.0.0 does not block', (tester) async {
      await _pump(tester, installed: '1.0.0', minAppVersion: '0.0.0');

      expect(find.text('Atualização necessária'), findsNothing);
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('missing minAppVersion does not block', (tester) async {
      await _pump(tester, installed: '1.0.0');

      expect(find.text('Atualização necessária'), findsNothing);
      expect(find.text('app'), findsOneWidget);
    });

    testWidgets('invalid minAppVersion never blocks', (tester) async {
      await _pump(tester, installed: '1.0.0', minAppVersion: 'abc');

      expect(find.text('Atualização necessária'), findsNothing);
      expect(find.text('app'), findsOneWidget);
    });
  });
}
