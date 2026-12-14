import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';

import 'localized_harness.dart';

class FakePdfPages {
  void Function(int pageCount)? ready;
  ValueChanged<int>? pageChanged;
  VoidCallback? failed;
  String? path;

  Widget build(
    BuildContext context, {
    required String path,
    required void Function(int pageCount) onReady,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onError,
  }) {
    this.path = path;
    ready = onReady;
    pageChanged = onPageChanged;
    failed = onError;
    return const SizedBox(key: Key('pdf-pages'));
  }
}

void main() {
  late FakePdfPages pages;
  late List<(int, int)> positions;

  setUp(() {
    pages = FakePdfPages();
    positions = [];
  });

  Future<void> pumpView(WidgetTester tester) async {
    await tester.pumpWidget(
      localizedHarness(
        Scaffold(
          body: VanepPdfView(
            path: '/cache/contrato.pdf',
            pagesBuilder: pages.build,
            onPageChanged: (page, pageCount) =>
                positions.add((page, pageCount)),
          ),
        ),
      ),
    );
  }

  testWidgets('renders the file without an indicator until it loads', (
    tester,
  ) async {
    await pumpView(tester);

    expect(pages.path, '/cache/contrato.pdf');
    expect(find.byKey(const Key('pdf-pages')), findsOneWidget);
    expect(find.textContaining('Página'), findsNothing);
  });

  testWidgets('shows and reports the current page of the total', (
    tester,
  ) async {
    await pumpView(tester);

    pages.ready!(5);
    await tester.pump();
    expect(find.text('Página 1 de 5'), findsOneWidget);

    pages.pageChanged!(3);
    await tester.pump();

    expect(find.text('Página 3 de 5'), findsOneWidget);
    expect(positions, [(1, 5), (3, 5)]);
  });

  testWidgets('an unreadable file says so instead of the pages', (
    tester,
  ) async {
    await pumpView(tester);

    pages.failed!();
    await tester.pump();

    expect(find.text('Não deu para abrir o arquivo.'), findsOneWidget);
    expect(find.byKey(const Key('pdf-pages')), findsNothing);
  });

  testWidgets('the viewer page has the title, the caption and the actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      localizedHarness(
        VanepPdfViewerPage(
          path: '/cache/contrato.pdf',
          title: 'Contrato',
          caption: 'contrato-fernanda.pdf',
          pagesBuilder: pages.build,
          actions: [
            IconButton(
              tooltip: 'Compartilhar',
              icon: const Icon(Icons.share_outlined),
              onPressed: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('Contrato'), findsOneWidget);
    expect(find.text('contrato-fernanda.pdf'), findsOneWidget);
    expect(find.byTooltip('Compartilhar'), findsOneWidget);
    expect(find.byKey(const Key('pdf-pages')), findsOneWidget);
  });
}
