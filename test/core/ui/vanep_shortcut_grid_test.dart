import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_shortcut_grid.dart';

import 'localized_host.dart';

void main() {
  testWidgets('two shortcuts per line, and an odd one keeps its size', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      localizedHost(
        VanepShortcutGrid(
          shortcuts: [
            for (final label in ['Conversar', 'Rota de hoje', 'Contrato'])
              VanepShortcut(
                icon: Icons.chat_bubble_outline,
                label: label,
                onTap: () => taps.add(label),
              ),
          ],
        ),
      ),
    );

    Rect tileAt(int index) =>
        tester.getRect(find.byType(VanepShortcutTile).at(index));
    expect(tileAt(0).top, tileAt(1).top);
    expect(tileAt(2).top, greaterThan(tileAt(0).bottom));
    expect(tileAt(2).width, tileAt(0).width);
    await tester.tap(find.text('Rota de hoje'));
    expect(taps, ['Rota de hoje']);
  });

  testWidgets('a fact has its label at the left and its value at the right', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepInfoCard(
          items: [
            VanepInfoItem(label: 'Motorista', value: 'João Pedro Lima'),
            VanepInfoItem(
              label: 'Início',
              value: '1º fev',
              icon: Icons.event_outlined,
            ),
          ],
        ),
      ),
    );

    expect(
      tester.getTopLeft(find.text('João Pedro Lima')).dx,
      greaterThan(tester.getTopRight(find.text('Motorista')).dx),
    );
    expect(find.byIcon(Icons.event_outlined), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
  });
}
