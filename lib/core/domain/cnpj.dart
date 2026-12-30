import 'package:vanep_mobile/core/domain/digits.dart';

const int cnpjDigitCount = 14;

bool isBlankOrCompleteCnpj(String raw) =>
    raw.trim().isEmpty || extractDigits(raw).length == cnpjDigitCount;
