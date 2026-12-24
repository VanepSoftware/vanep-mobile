import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';

const testPhoneSize = Size(390, 844);

const testSmallPhoneSize = Size(320, 568);

void useTestScreen(WidgetTester tester, [Size size = testPhoneSize]) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
}

Widget clientVansApp(
  Widget home, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: brightness == Brightness.light
        ? VanepTheme.light()
        : VanepTheme.dark(),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('pt'),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  );
}

// A card alone on the screen, at the size the deck gives it.
Widget clientVanCardApp(
  Widget card, {
  double width = 322,
  double textScale = 1,
}) {
  return clientVansApp(
    textScale: textScale,
    Scaffold(
      body: Center(
        child: SizedBox(width: width, height: 234 * textScale, child: card),
      ),
    ),
  );
}

class RecordedVanActions {
  final calls = <String>[];

  late final ClientVanActions actions = ClientVanActions(
    onSearchVans: () => calls.add('search'),
    onChat: (van) => calls.add('chat ${van.token}'),
    onOpenContract: (token) => calls.add('contract $token'),
    onOpenDriverProfile: (token) => calls.add('driver $token'),
    onOpenPersonalData: () => calls.add('personal data'),
    onTalkToVanep: () => calls.add('support'),
  );
}
