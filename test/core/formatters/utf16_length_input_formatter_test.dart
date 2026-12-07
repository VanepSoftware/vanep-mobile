import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/formatters/utf16_length_input_formatter.dart';

void main() {
  const formatter = Utf16LengthInputFormatter(5);

  TextEditingValue type(String text) => formatter.formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    ),
  );

  test('keeps a text within the limit', () {
    expect(type('abcde').text, 'abcde');
  });

  test('cuts a longer text at the limit', () {
    final value = type('abcdefg');

    expect(value.text, 'abcde');
    expect(value.selection, const TextSelection.collapsed(offset: 5));
  });

  test('an emoji counts as two, as the back counts it', () {
    expect(type('abc😀d').text, 'abc😀');
  });

  test('never keeps half of an emoji', () {
    expect(type('abcd😀').text, 'abcd');
  });

  test('lets a word being composed through until it ends', () {
    final value = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: 'abcdefg',
        composing: TextRange(start: 4, end: 7),
      ),
    );

    expect(value.text, 'abcdefg');
  });
}
