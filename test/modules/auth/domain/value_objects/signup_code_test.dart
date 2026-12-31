import 'package:flutter_test/flutter_test.dart';

import '../../account_fixtures.dart';

void main() {
  test('is usable for the same e-mail, however it was typed', () {
    expect(sentSignupCode.isUsableFor(' Ana@Vanep.com.br ', signupNow), isTrue);
  });

  test('is not usable for another e-mail', () {
    expect(sentSignupCode.isUsableFor('bia@vanep.com.br', signupNow), isFalse);
  });

  test('is not usable once it expired', () {
    expect(
      sentSignupCode.isUsableFor('ana@vanep.com.br', sentSignupCode.expiresAt),
      isFalse,
    );
  });
}
