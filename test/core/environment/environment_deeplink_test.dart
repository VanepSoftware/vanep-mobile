import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/environment/environment.dart';

void main() {
  group('normalizeDeeplinkHost', () {
    test('trims, unquotes and lowercases the host', () {
      for (final value in [
        'www.vanep.com.br',
        '  www.vanep.com.br  ',
        '"www.vanep.com.br"',
        "'www.vanep.com.br'",
        'WWW.Vanep.com.BR',
      ]) {
        expect(normalizeDeeplinkHost(value), 'www.vanep.com.br', reason: value);
      }
    });

    test('rejects a scheme, a port, a slash, a space or an empty value', () {
      for (final value in [
        'https://www.vanep.com.br',
        'www.vanep.com.br/',
        'www.vanep.com.br:443',
        'www vanep.com.br',
        '""',
        '',
      ]) {
        expect(
          () => normalizeDeeplinkHost(value),
          throwsArgumentError,
          reason: value,
        );
      }
    });
  });
}
