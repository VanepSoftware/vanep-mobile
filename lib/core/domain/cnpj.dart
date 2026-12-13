const int cnpjDigitCount = 14;

String extractCnpjDigits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

bool isBlankOrCompleteCnpj(String raw) =>
    raw.trim().isEmpty || extractCnpjDigits(raw).length == cnpjDigitCount;
