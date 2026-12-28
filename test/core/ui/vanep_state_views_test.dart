import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_closed_card.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';

import 'localized_harness.dart';
import 'localized_host.dart';

void main() {
  testWidgets('an empty list shows the drawing and its action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      localizedHost(
        VanepEmptyState(
          illustration: VanepIllustrationAsset.contractNone,
          title: 'Nenhum contrato ainda',
          text: 'Quando você aceitar uma proposta, o contrato aparece aqui.',
          actionLabel: 'Ver propostas',
          actionIcon: Icons.request_quote_outlined,
          onAction: () => taps++,
        ),
      ),
    );

    expect(
      tester.widget<VanepIllustration>(find.byType(VanepIllustration)).asset,
      VanepIllustrationAsset.contractNone,
    );
    await tester.tap(find.text('Ver propostas'));
    expect(taps, 1);
  });

  testWidgets('an empty list may have no action', (tester) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepEmptyState(
          illustration: VanepIllustrationAsset.contractNone,
          title: 'Nenhum contrato encerrado',
        ),
      ),
    );

    expect(find.byType(VanepPrimaryButton), findsNothing);
  });

  testWidgets('a failure says so and retries, in a page or in a list', (
    tester,
  ) async {
    var retries = 0;
    final view = VanepLoadFailedView(onRetry: () => retries++);
    await tester.pumpWidget(localizedHarness(Scaffold(body: view)));

    expect(find.text('Não foi possível carregar'), findsOneWidget);
    expect(find.text('Confira sua internet e tente de novo.'), findsOneWidget);
    await tester.tap(find.text('Tentar novamente'));

    await tester.pumpWidget(
      localizedHarness(Scaffold(body: ListView(children: [view]))),
    );
    await tester.tap(find.text('Tentar novamente'));
    expect(retries, 2);
  });

  testWidgets('what ended is one red card with the reason and the note', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHost(
        const VanepClosedCard(
          icon: Icons.event_busy_outlined,
          title: 'Motorista indisponível',
          text: 'O trajeto ou os horários não podem ser atendidos.',
          note: 'Este contrato não tem validade.',
        ),
      ),
    );

    expect(
      tester.widget<VanepCard>(find.byType(VanepCard)).color,
      VanepPalette.light.dangerSurface,
    );
    expect(find.text('Motorista indisponível'), findsOneWidget);
    expect(find.text('Este contrato não tem validade.'), findsOneWidget);
  });
}
