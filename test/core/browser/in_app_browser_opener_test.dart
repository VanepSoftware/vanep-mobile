import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vanep_mobile/core/browser/in_app_browser_opener.dart';

void main() {
  final page = Uri.parse('https://painel.autentique.com.br/assinar/abc');

  test('a page opens in the in-app browser of the system', () async {
    final launches = <(Uri, LaunchMode)>[];
    final opener = InAppBrowserOpener(
      launch: (url, {mode = LaunchMode.platformDefault}) async {
        launches.add((url, mode));
        return true;
      },
    );

    expect(await opener.open(page), isTrue);
    expect(launches, [(page, LaunchMode.inAppBrowserView)]);
  });

  test('a page the system did not open is reported as not opened', () async {
    final opener = InAppBrowserOpener(
      launch: (url, {mode = LaunchMode.platformDefault}) async => false,
    );

    expect(await opener.open(page), isFalse);
  });

  test('a platform error is reported as not opened', () async {
    final opener = InAppBrowserOpener(
      launch: (url, {mode = LaunchMode.platformDefault}) async =>
          throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    expect(await opener.open(page), isFalse);
  });
}
