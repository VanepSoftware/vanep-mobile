import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver/presentation/pages/driver_home_tab.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_shortcuts.dart';

import '../driver_home_fixture.dart';

Widget darkHarness(DriverHomeCubit cubit) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: VanepTheme.dark(),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('pt'),
  home: Scaffold(
    body: BlocProvider.value(
      value: cubit,
      child: DriverHomeTab(
        displayName: 'Carlos Souza',
        onMenuTapped: () {},
        onNotificationsTapped: () {},
      ),
    ),
  ),
);

void main() {
  for (final phase in HomePhase.values) {
    testWidgets('$phase follows the dark palette', (tester) async {
      // Tall enough for the lazy list to build every section.
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final cubit = DriverHomeCubit(
        repository: DriverHomeFixtureRepository(driverHomeFixture(phase)),
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(darkHarness(cubit));
      await tester.pumpAndSettle();

      final shortcutsTitle = tester.widget<Text>(find.text('Atalhos'));
      expect(shortcutsTitle.style?.color, VanepPalette.dark.textPrimary);

      final tiles = find.descendant(
        of: find.byType(DriverHomeShortcuts),
        matching: find.byType(OutlinedButton),
      );
      expect(tiles, findsNWidgets(6));
      for (final tile in tester.widgetList<OutlinedButton>(tiles)) {
        for (final states in [
          <WidgetState>{},
          {WidgetState.disabled},
        ]) {
          expect(
            tile.style?.backgroundColor?.resolve(states),
            VanepPalette.dark.card,
          );
        }
      }

      final lightInks = {
        VanepPalette.light.textPrimary,
        VanepPalette.light.textSecondary,
      };
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(
          lightInks.contains(text.style?.color),
          isFalse,
          reason: '"${text.data}" uses a light theme ink',
        );
      }

      for (final container in tester.widgetList<Container>(
        find.descendant(
          of: find.byType(DriverHomeShortcuts),
          matching: find.byType(Container),
        ),
      )) {
        final decoration = container.decoration;
        if (decoration is BoxDecoration && decoration.color != null) {
          expect(decoration.color, VanepPalette.dark.iconSurface);
        }
      }
    });
  }
}
