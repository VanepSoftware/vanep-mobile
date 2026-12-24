import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';

const urlLauncherChannel = MethodChannel('plugins.flutter.io/url_launcher');

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(urlLauncherChannel, null));

  test('opens the dialer with the number', () async {
    final launched = <Object?>[];
    messenger.setMockMethodCallHandler(urlLauncherChannel, (call) async {
      launched.add((call.arguments as Map)['url']);
      return true;
    });

    final called = await const UrlLauncherPhoneCaller().callPhone(
      '(61) 99999-0000',
    );

    expect(called, isTrue);
    expect(launched, ['tel:61999990000']);
  });

  test('a device that cannot call is an answer, not an error', () async {
    messenger.setMockMethodCallHandler(
      urlLauncherChannel,
      (_) async => throw PlatformException(code: 'ACTIVITY_NOT_FOUND'),
    );

    expect(
      await const UrlLauncherPhoneCaller().callPhone('(61) 99999-0000'),
      isFalse,
    );
  });

  test('a formatted phone becomes a dialable tel uri', () {
    expect(phoneCallUri('(61) 99999-0000').toString(), 'tel:61999990000');
  });

  test('the country prefix is kept', () {
    expect(phoneCallUri('+55 61 99999-0000').toString(), 'tel:+5561999990000');
  });
}
