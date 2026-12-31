import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:vanep_mobile/l10n/app_localizations.dart';

Widget localizedHarness(
  Widget home, {
  List<NavigatorObserver> navigatorObservers = const [],
}) {
  return MaterialApp(
    navigatorObservers: navigatorObservers,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('pt'),
    home: home,
  );
}
