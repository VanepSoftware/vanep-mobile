import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/app.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';

import 'app_negotiation_routes_test.dart' show negotiationRouteHarness;

void main() {
  testWidgets('a document PDF opens in the viewer of the app', (tester) async {
    await tester.pumpWidget(
      negotiationRouteHarness(
        UserType.driver,
        Builder(
          builder: (context) => TextButton(
            onPressed: () => openDocumentPdf(
              context,
              DocumentType.driverLicense,
              '/tmp/vanep_documents/cnh.pdf',
            ),
            child: const Text('Abrir PDF'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir PDF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    final viewer = tester.widget<VanepPdfViewerPage>(
      find.byType(VanepPdfViewerPage),
    );
    expect(viewer.path, '/tmp/vanep_documents/cnh.pdf');
    expect(viewer.title, 'CNH');
  });
}
