import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/legal/legal_page_opener.dart';
import 'package:vanep_mobile/core/ui/vanep_legal_consent_text.dart';

import '../../modules/auth/presentation/auth_test_harness.dart';
import '../legal/legal_mocks.dart';

void main() {
  late MockLegalPageOpener opener;
  late int sentenceTaps;

  setUpAll(() => registerFallbackValue(LegalPage.termsOfUse));

  setUp(() {
    sentenceTaps = 0;
    opener = MockLegalPageOpener();
    getIt.registerSingleton<LegalPageOpener>(opener);
    addTearDown(getIt.reset);
  });

  Widget consent() => authTestApp(
    Scaffold(
      body: Center(
        child: GestureDetector(
          onTap: () => sentenceTaps++,
          child: const VanepLegalConsentText(style: TextStyle(fontSize: 16)),
        ),
      ),
    ),
  );

  void givenPagesOpen(bool opened) {
    when(() => opener.openLegalPage(any())).thenAnswer((_) async => opened);
  }

  testWidgets('names both documents in one sentence', (tester) async {
    await tester.pumpWidget(consent());

    expect(
      find.text(
        'Li e aceito os Termos de Uso e a Política de Privacidade',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  for (final (label, page) in [
    ('Termos de Uso', LegalPage.termsOfUse),
    ('Política de Privacidade', LegalPage.privacyPolicy),
  ]) {
    testWidgets('tapping $label opens it without accepting', (tester) async {
      givenPagesOpen(true);

      await tester.pumpWidget(consent());
      await tester.tapOnText(find.textRange.ofSubstring(label));
      await tester.pump();

      verify(() => opener.openLegalPage(page)).called(1);
      expect(sentenceTaps, 0);
      expect(find.byType(SnackBar), findsNothing);
    });
  }

  testWidgets('tapping outside the links reaches the form', (tester) async {
    await tester.pumpWidget(consent());
    await tester.tapOnText(find.textRange.ofSubstring('Li e aceito'));

    expect(sentenceTaps, 1);
    verifyNever(() => opener.openLegalPage(any()));
  });

  testWidgets('a page that does not open is reported', (tester) async {
    givenPagesOpen(false);

    await tester.pumpWidget(consent());
    await tester.tapOnText(find.textRange.ofSubstring('Termos de Uso'));
    await tester.pump();

    expect(
      find.text('Não foi possível abrir a página. Tente novamente.'),
      findsOneWidget,
    );
  });
}
