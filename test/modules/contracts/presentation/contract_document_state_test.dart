import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_document_state.dart';

import '../contracts_fixtures.dart';

void main() {
  test('each state of the back has its view', () {
    ContractDocumentView viewOf(
      ContractDocumentAvailability availability, {
      bool isSlow = false,
    }) => contractDocumentViewOf(
      TestContractDocumentInfo(availability: availability),
      isSlow: isSlow,
    );

    expect(
      {
        for (final availability in ContractDocumentAvailability.values)
          availability: viewOf(availability),
      },
      {
        ContractDocumentAvailability.pending: ContractDocumentView.generating,
        ContractDocumentAvailability.ready: ContractDocumentView.ready,
        ContractDocumentAvailability.failed: ContractDocumentView.unavailable,
        ContractDocumentAvailability.unknown: ContractDocumentView.unavailable,
      },
    );
    expect(
      viewOf(ContractDocumentAvailability.pending, isSlow: true),
      ContractDocumentView.slow,
    );
    expect(
      contractDocumentViewOf(null, isSlow: true),
      ContractDocumentView.none,
    );
  });
}
