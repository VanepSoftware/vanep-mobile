import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  List<String> labelsOf(DocumentSituation situation) => [
    for (final type in DocumentType.values)
      documentSituationLabel(l10n, type, situation),
  ];

  test('an expired document agrees in gender with its name', () {
    expect(labelsOf(DocumentSituation.expired), [
      'CNH vencida',
      'Curso especializado vencido',
      'Certidão criminal vencida',
      'Alvará municipal vencido',
      'CRLV vencido',
      'Vistoria vencida',
      'Autorização escolar vencida',
    ]);
  });

  test('a rejected document agrees in gender with its name', () {
    expect(labelsOf(DocumentSituation.rejected), [
      'CNH recusada',
      'Curso especializado recusado',
      'Certidão criminal recusada',
      'Alvará municipal recusado',
      'CRLV recusado',
      'Vistoria recusada',
      'Autorização escolar recusada',
    ]);
  });

  test('a missing document is pending', () {
    expect(labelsOf(DocumentSituation.missing), [
      'CNH pendente',
      'Curso especializado pendente',
      'Certidão criminal pendente',
      'Alvará municipal pendente',
      'CRLV pendente',
      'Vistoria pendente',
      'Autorização escolar pendente',
    ]);
  });

  test('a document in review says so', () {
    expect(labelsOf(DocumentSituation.inReview), [
      'CNH em análise',
      'Curso especializado em análise',
      'Certidão criminal em análise',
      'Alvará municipal em análise',
      'CRLV em análise',
      'Vistoria em análise',
      'Autorização escolar em análise',
    ]);
  });

  test('English has one form for every document', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));

    expect(
      documentSituationLabel(
        en,
        DocumentType.vehicleInspection,
        DocumentSituation.expired,
      ),
      'Inspection expired',
    );
  });

  test('inside a sentence the name starts lowercase, but not acronyms', () {
    expect(
      documentSituationInSentence(
        l10n,
        DocumentType.vehicleInspection,
        DocumentSituation.expired,
      ),
      'vistoria vencida',
    );
    expect(
      documentSituationInSentence(
        l10n,
        DocumentType.vehicleRegistration,
        DocumentSituation.expired,
      ),
      'CRLV vencido',
    );
    expect(
      documentSituationInSentence(
        l10n,
        DocumentType.driverLicense,
        DocumentSituation.rejected,
      ),
      'CNH recusada',
    );
  });
}
