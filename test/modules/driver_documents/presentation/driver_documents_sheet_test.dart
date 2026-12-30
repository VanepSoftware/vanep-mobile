import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/driver_compliance_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/widgets/driver_documents_sheet.dart';

import '../driver_documents_fixture.dart';
import 'documents_pages_harness.dart';

TestVehicle vanWith(List<TestRequirement> requirements) => TestVehicle(
  token: 'van',
  plate: 'SDF4E21',
  model: 'Sprinter',
  requirements: requirements,
);

final upToDateVan = vanWith([
  approved(DocumentType.vehicleRegistration, expiresAt: DateTime(2027, 6, 1)),
  approved(DocumentType.vehicleInspection, expiresAt: DateTime(2027, 4, 1)),
  approved(
    DocumentType.schoolVehicleAuthorization,
    expiresAt: DateTime(2027, 9, 1),
  ),
]);

void main() {
  Future<List<DriverDocumentsGroup?>> pumpOpener(
    WidgetTester tester,
    DriverComplianceState state,
  ) async {
    final chosen = <DriverDocumentsGroup?>[];
    final cubit = complianceCubitWith(state);
    await tester.pumpWidget(
      documentsHarness(
        cubit,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => chosen.add(
                await showDriverDocumentsSheet(context, compliance: cubit),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    return chosen;
  }

  testWidgets('M0 lists personal and van documents with what is pending', (
    tester,
  ) async {
    await pumpOpener(
      tester,
      DriverComplianceState.ready(
        TestCompliance(
          driverRequirements: [
            approved(
              DocumentType.driverLicense,
              expiresAt: DateTime(2031, 8, 12),
            ),
            underReview(DocumentType.schoolDriverCourse),
            rejected(DocumentType.criminalRecord),
            missing(DocumentType.municipalAuthorization, optional: true),
          ],
          vehicles: [upToDateVan],
        ),
      ),
    );

    expect(find.text('Documentos'), findsOneWidget);
    expect(find.text('Pessoais'), findsOneWidget);
    expect(find.text('Vans'), findsOneWidget);
    expect(find.text('1 pendente'), findsOneWidget);
    expect(find.text('Em dia'), findsNothing);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('a van with missing documents warns on the Vans row', (
    tester,
  ) async {
    await pumpOpener(
      tester,
      DriverComplianceState.ready(
        TestCompliance(
          vehicles: [
            vanWith([
              missing(DocumentType.vehicleRegistration),
              missing(DocumentType.schoolVehicleAuthorization),
              approved(
                DocumentType.vehicleInspection,
                expiresAt: DateTime(2027, 4, 1),
              ),
            ]),
          ],
        ),
      ),
    );

    expect(find.text('2 pendentes'), findsOneWidget);
  });

  testWidgets('rows show no warning while the documents load', (tester) async {
    await pumpOpener(tester, const DriverComplianceState.loading());

    expect(find.text('Pessoais'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  for (final (label, group) in [
    ('Pessoais', DriverDocumentsGroup.personal),
    ('Vans', DriverDocumentsGroup.vans),
  ]) {
    testWidgets('tapping $label closes M0 with that choice', (tester) async {
      final chosen = await pumpOpener(
        tester,
        DriverComplianceState.ready(TestCompliance()),
      );

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(chosen, [group]);
      expect(find.text('Pessoais'), findsNothing);
    });
  }
}
