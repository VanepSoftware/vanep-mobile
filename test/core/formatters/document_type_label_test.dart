import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

void main() {
  test('labels every document type in Portuguese', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('pt'));

    expect(DocumentType.values.map((type) => documentTypeLabel(l10n, type)), [
      'CNH',
      'Curso especializado',
      'Certidão criminal',
      'Alvará municipal',
      'CRLV',
      'Vistoria semestral',
      'Autorização escolar',
    ]);
  });
}
