import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vanep_mobile/core/app_update/min_app_version.dart';
import 'package:vanep_mobile/core/app_update/play_store.dart';

void main() {
  group('isBelowMinAppVersion', () {
    test('blocks when installed is below the minimum', () {
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.0',
          minAppVersion: '1.0.1',
        ),
        isTrue,
      );
    });

    test('does not block when installed equals the minimum', () {
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.1',
          minAppVersion: '1.0.1',
        ),
        isFalse,
      );
    });

    test('does not block when installed is above the minimum', () {
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.2',
          minAppVersion: '1.0.1',
        ),
        isFalse,
      );
    });

    test('ignores the build number', () {
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.0+27',
          minAppVersion: '1.0.1',
        ),
        isTrue,
      );
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.1+28',
          minAppVersion: '1.0.1',
        ),
        isFalse,
      );
    });

    test('default 0.0.0 never blocks', () {
      expect(
        isBelowMinAppVersion(
          installedVersion: '1.0.0',
          minAppVersion: '0.0.0',
        ),
        isFalse,
      );
    });

    test('null, empty or invalid values never block', () {
      expect(
        isBelowMinAppVersion(installedVersion: '1.0.0', minAppVersion: null),
        isFalse,
      );
      expect(
        isBelowMinAppVersion(installedVersion: '1.0.0', minAppVersion: ''),
        isFalse,
      );
      expect(
        isBelowMinAppVersion(installedVersion: '1.0.0', minAppVersion: 'abc'),
        isFalse,
      );
      expect(
        isBelowMinAppVersion(
          installedVersion: null,
          minAppVersion: '1.0.1',
        ),
        isFalse,
      );
    });
  });

  group('openVanepPlayStore', () {
    test('opens market:// when the Play Store app can handle it', () async {
      final launched = <Uri>[];
      await openVanepPlayStore(
        canLaunch: (url) async => url == vanepPlayMarketUri,
        launch: (url, {LaunchMode mode = LaunchMode.platformDefault}) async {
          launched.add(url);
          return true;
        },
      );
      expect(launched, [vanepPlayMarketUri]);
    });

    test('falls back to HTTPS when market:// cannot be launched', () async {
      final launched = <Uri>[];
      await openVanepPlayStore(
        canLaunch: (url) async => false,
        launch: (url, {LaunchMode mode = LaunchMode.platformDefault}) async {
          launched.add(url);
          return true;
        },
      );
      expect(launched, [vanepPlayHttpUri]);
    });

    test('falls back to HTTPS when market:// launch throws', () async {
      final launched = <Uri>[];
      await openVanepPlayStore(
        canLaunch: (url) async => url == vanepPlayMarketUri,
        launch: (url, {LaunchMode mode = LaunchMode.platformDefault}) async {
          if (url == vanepPlayMarketUri) {
            throw Exception('no store');
          }
          launched.add(url);
          return true;
        },
      );
      expect(launched, [vanepPlayHttpUri]);
    });
  });
}
