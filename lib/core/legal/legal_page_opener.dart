import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';

abstract class LegalPageOpener {
  Future<bool> openLegalPage(LegalPage page);
}

class UrlLauncherLegalPageOpener implements LegalPageOpener {
  const UrlLauncherLegalPageOpener({this.browser = const InAppBrowserOpener()});

  final InAppBrowserOpener browser;

  @override
  Future<bool> openLegalPage(LegalPage page) => browser.open(page.url);
}
