import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';

import 'localized_harness.dart';

void main() {
  Future<String?> openSheet(
    WidgetTester tester, {
    bool primaryEnabled = true,
  }) async {
    String? result;
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showVanepSheet<String>(
                context: context,
                builder: (sheetContext) => VanepSheetLayout(
                  title: 'Proposta expirada',
                  secondaryLabel: 'Fechar',
                  onSecondary: () => Navigator.of(sheetContext).pop('close'),
                  primaryLabel: 'Abrir conversa',
                  onPrimary: primaryEnabled
                      ? () => Navigator.of(sheetContext).pop('chat')
                      : null,
                  children: const [Text('A validade terminou.')],
                ),
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('a sheet starts with the drag handle', (tester) async {
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepSheetLayout(
            title: 'Aceitar proposta',
            secondaryLabel: 'Voltar',
            onSecondary: () {},
            primaryLabel: 'Aceitar',
            onPrimary: null,
            children: const [],
          ),
        ),
      ),
    );

    expect(find.byType(VanepSheetHandle), findsOneWidget);
  });

  testWidgets('shows the title, the content and both actions', (tester) async {
    await openSheet(tester);

    expect(find.text('Proposta expirada'), findsOneWidget);
    expect(find.text('A validade terminou.'), findsOneWidget);
    expect(find.text('Fechar'), findsOneWidget);
    expect(find.text('Abrir conversa'), findsOneWidget);
  });

  testWidgets('each action answers what the sheet returns', (tester) async {
    String? result;
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showVanepSheet<String>(
                context: context,
                builder: (sheetContext) => VanepSheetLayout(
                  title: 'Título',
                  secondaryLabel: 'Fechar',
                  onSecondary: () => Navigator.of(sheetContext).pop('close'),
                  primaryLabel: 'Seguir',
                  onPrimary: () => Navigator.of(sheetContext).pop('go'),
                  children: const [],
                ),
              );
            },
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();

    expect(result, 'go');
    expect(find.text('Título'), findsNothing);
  });

  testWidgets('a primary action without a callback is disabled', (
    tester,
  ) async {
    await openSheet(tester, primaryEnabled: false);

    expect(
      tester
          .widget<VanepPrimaryButton>(find.byType(VanepPrimaryButton))
          .onPressed,
      isNull,
    );
  });

  testWidgets('a sheet without drag does not close when dragged down', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHarness(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showVanepSheet<void>(
              context: context,
              enableDrag: false,
              builder: (_) => const SizedBox(
                height: 300,
                child: Center(child: Text('Enviando a recusa')),
              ),
            ),
            child: const Text('Abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Enviando a recusa'), const Offset(0, 500));
    await tester.pumpAndSettle();

    expect(find.text('Enviando a recusa'), findsOneWidget);
  });
}
