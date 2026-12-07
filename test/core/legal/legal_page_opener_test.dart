import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';
import 'package:vanep_mobile/core/legal/legal_container.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/legal/legal_page_opener.dart';

void main() {
  test('each document points to its official page', () {
    expect(
      LegalPage.termsOfUse.url.toString(),
      'https://www.vanep.com.br/termos',
    );
    expect(
      LegalPage.privacyPolicy.url.toString(),
      'https://www.vanep.com.br/privacidade',
    );
  });

  test('a document opens in the in-app browser', () async {
    final launches = <(Uri, LaunchMode)>[];
    final opener = UrlLauncherLegalPageOpener(
      browser: InAppBrowserOpener(
        launch: (url, {mode = LaunchMode.platformDefault}) async {
          launches.add((url, mode));
          return true;
        },
      ),
    );

    final opened = await opener.openLegalPage(LegalPage.termsOfUse);

    expect(opened, isTrue);
    expect(launches, [(LegalPage.termsOfUse.url, LaunchMode.inAppBrowserView)]);
  });

  test('a platform error is reported as not opened', () async {
    final opener = UrlLauncherLegalPageOpener(
      browser: InAppBrowserOpener(
        launch: (url, {mode = LaunchMode.platformDefault}) async =>
            throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      ),
    );

    expect(await opener.openLegalPage(LegalPage.privacyPolicy), isFalse);
  });

  test('the container registers the opener', () {
    final getIt = GetIt.asNewInstance();

    registerLegalDependencies(getIt);

    expect(getIt<LegalPageOpener>(), isA<UrlLauncherLegalPageOpener>());
  });
}
