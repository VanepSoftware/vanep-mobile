import 'package:flutter/services.dart';

// Limits the text by UTF-16 code units, the way Dart's String.length and the
// back count it. TextField.maxLength counts characters, so an emoji would let
// the field hold more than the limit the counter and the back allow.
class Utf16LengthInputFormatter extends TextInputFormatter {
  const Utf16LengthInputFormatter(this.maxLength);

  final int maxLength;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    final isComposing =
        newValue.composing.isValid && !newValue.composing.isCollapsed;
    if (text.length <= maxLength || isComposing) return newValue;
    final cutsSurrogatePair =
        maxLength > 0 && isLeadSurrogate(text.codeUnitAt(maxLength - 1));
    final end = cutsSurrogatePair ? maxLength - 1 : maxLength;
    final truncated = text.substring(0, end);
    return TextEditingValue(
      text: truncated,
      selection: TextSelection.collapsed(
        offset: newValue.selection.baseOffset.clamp(0, truncated.length),
      ),
    );
  }

  bool isLeadSurrogate(int unit) => unit >= 0xD800 && unit <= 0xDBFF;
}
