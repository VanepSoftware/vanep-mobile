import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/digits.dart';

void main() {
  test('keeps only the digits of a masked value', () {
    expect(extractDigits('12.345.678/0001-90'), '12345678000190');
    expect(extractDigits('(11) 91234-5678'), '11912345678');
  });

  test('returns an empty text when there are no digits', () {
    expect(extractDigits(''), '');
    expect(extractDigits('abc -./'), '');
  });
}
