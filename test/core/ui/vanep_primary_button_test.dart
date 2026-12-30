import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';

import 'localized_harness.dart';

void main() {
  Future<void> pumpButton(WidgetTester tester, VanepPrimaryButton button) {
    return tester.pumpWidget(localizedHarness(Scaffold(body: button)));
  }

  ButtonStyle styleOf(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton)).style!;

  testWidgets('a neutral disabled button is gray, with its spinner', (
    tester,
  ) async {
    await pumpButton(
      tester,
      const VanepPrimaryButton(
        label: 'Gerando documento…',
        onPressed: null,
        neutralWhenDisabled: true,
        leading: CircularProgressIndicator(),
      ),
    );

    final style = styleOf(tester);
    const disabled = {WidgetState.disabled};
    expect(
      style.backgroundColor?.resolve(disabled),
      VanepPalette.light.disabledSurface,
    );
    expect(
      style.foregroundColor?.resolve(disabled),
      VanepPalette.light.disabledText,
    );
    expect(find.text('Gerando documento…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a locked button is gray with a lock, and still answers taps', (
    tester,
  ) async {
    var taps = 0;
    await pumpButton(
      tester,
      VanepPrimaryButton(
        label: 'Salvar',
        onPressed: () => taps++,
        isLocked: true,
      ),
    );

    final style = styleOf(tester);
    expect(
      style.backgroundColor?.resolve({}),
      VanepPalette.light.disabledSurface,
    );
    expect(style.foregroundColor?.resolve({}), VanepPalette.light.disabledText);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);

    await tester.tap(find.text('Salvar'));

    expect(taps, 1);
  });

  testWidgets('a disabled button keeps the faded action color by default', (
    tester,
  ) async {
    await pumpButton(
      tester,
      const VanepPrimaryButton(label: 'Assinar contrato', onPressed: null),
    );

    expect(
      styleOf(tester).backgroundColor?.resolve({WidgetState.disabled}),
      VanepPalette.light.action.withValues(alpha: 0.45),
    );
  });

  testWidgets('a destructive button is red, and faded red when disabled', (
    tester,
  ) async {
    await pumpButton(
      tester,
      VanepPrimaryButton(
        label: 'Recusar contrato',
        onPressed: () {},
        isDestructive: true,
      ),
    );

    final style = styleOf(tester);
    expect(style.backgroundColor?.resolve({}), VanepPalette.light.danger);
    expect(
      style.backgroundColor?.resolve({WidgetState.disabled}),
      VanepPalette.light.danger.withValues(alpha: 0.45),
    );
  });
}
