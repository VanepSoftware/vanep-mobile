import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';

import 'localized_harness.dart';

void main() {
  testWidgets('shows the message, the detail and retries', (tester) async {
    var retries = 0;
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepErrorView(
            message: 'Não foi possível abrir o contrato',
            detail: 'Confira sua conexão e tente de novo.',
            retryLabel: 'Tentar de novo',
            onRetry: () => retries++,
          ),
        ),
      ),
    );

    expect(find.text('Não foi possível abrir o contrato'), findsOneWidget);
    expect(find.text('Confira sua conexão e tente de novo.'), findsOneWidget);
    await tester.tap(find.text('Tentar de novo'));

    expect(retries, 1);
  });
}
