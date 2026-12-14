import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/ui/vanep_outcome_header.dart';

void main() {
  Future<void> pumpHeader(WidgetTester tester, VanepOutcomeTone tone) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VanepOutcomeHeader(
            icon: Icons.block,
            tone: tone,
            title: 'Contrato cancelado',
            subtitle: 'A equipe Vanep cancelou este contrato.',
          ),
        ),
      ),
    );
  }

  BoxDecoration badgeOf(WidgetTester tester) {
    final badge = tester.widget<Container>(
      find
          .ancestor(
            of: find.byIcon(Icons.block),
            matching: find.byType(Container),
          )
          .first,
    );
    return badge.decoration! as BoxDecoration;
  }

  testWidgets('shows the icon, the title as a header and the subtitle', (
    tester,
  ) async {
    await pumpHeader(tester, VanepOutcomeTone.danger);

    expect(find.text('Contrato cancelado'), findsOneWidget);
    expect(find.text('A equipe Vanep cancelou este contrato.'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('Contrato cancelado')),
      matchesSemantics(label: 'Contrato cancelado', isHeader: true),
    );
  });

  testWidgets('the subtitle is optional', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: VanepOutcomeHeader(
            icon: Icons.task_alt,
            tone: VanepOutcomeTone.success,
            title: 'Contrato assinado!',
          ),
        ),
      ),
    );

    expect(find.text('Contrato assinado!'), findsOneWidget);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('a danger outcome is red', (tester) async {
    await pumpHeader(tester, VanepOutcomeTone.danger);

    expect(badgeOf(tester).color, VanepPalette.light.dangerSurface);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.block)).color,
      VanepPalette.light.danger,
    );
  });

  testWidgets('a success outcome is green', (tester) async {
    await pumpHeader(tester, VanepOutcomeTone.success);

    expect(badgeOf(tester).color, VanepPalette.light.successSurface);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.block)).color,
      VanepPalette.light.success,
    );
  });

  testWidgets('a warning outcome is amber', (tester) async {
    await pumpHeader(tester, VanepOutcomeTone.warning);

    expect(badgeOf(tester).color, VanepPalette.light.warningSurface);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.block)).color,
      VanepPalette.light.warningText,
    );
  });

  testWidgets('the dark theme uses the dark palette', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: VanepTheme.dark(),
        home: const Scaffold(
          body: VanepOutcomeHeader(
            icon: Icons.block,
            tone: VanepOutcomeTone.danger,
            title: 'Contrato cancelado',
            subtitle: 'x',
          ),
        ),
      ),
    );

    expect(badgeOf(tester).color, VanepPalette.dark.dangerSurface);
  });
}
