import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';

import '../contracts_json_fixtures.dart';

void main() {
  group('a contract', () {
    test('reads the parties, the period and the amounts in cents', () {
      final contract = ContractDto.fromJson(contractJson());

      expect(contract.token, '0e469d1279bb4276bfa3acbf9');
      expect(contract.status, ContractStatus.awaitingSignatures);
      expect(contract.clientName, 'Fernanda Dias');
      expect(contract.driverName, 'Helena Costa');
      expect(contract.vehicleToken, '4ef93a4bf03846b6a3c4dd150');
      expect(contract.startsOn, DateTime(2026, 12));
      expect(contract.endsOn, DateTime(2027, 9, 30));
      expect(contract.totalAmountCents, 420000);
      expect(contract.installments, 10);
      expect(contract.installmentAmountCents, 42000);
      expect(contract.lastInstallmentAmountCents, 42000);
      expect(contract.dueDay, 5);
    });

    test('reads the driver token and the moment of the acceptance', () {
      final contract = ContractDto.fromJson(contractJson());

      expect(contract.driverToken, '31f71888947b488a8b6e1bfc8');
      expect(
        contract.createdAt,
        DateTime.utc(2026, 11, 28, 7, 54, 45, 990, 618),
      );
    });

    test('reads each item with the full pickup address and the slots', () {
      final contract = ContractDto.fromJson(
        contractJson(
          items: [
            contractItemJson(),
            contractItemJson(
              dependentName: 'Ana Dias',
              pickupComplement: 'Ap 3',
            ),
          ],
        ),
      );

      final item = contract.items.first;
      expect(contract.items, hasLength(2));
      expect(item.dependentToken, '83b7943131fb4404bb5063b62');
      expect(item.dependentName, 'Pedro Dias');
      expect(item.schoolName, 'Escola Municipal Seed');
      expect(item.pickupStreet, 'Rua das Acácias');
      expect(item.pickupNumber, '250');
      expect(item.pickupComplement, isNull);
      expect(item.pickupNeighborhood, 'Centro');
      expect(item.pickupCityName, 'São Paulo');
      expect(item.pickupZipCode, '01001000');
      expect(contract.items.last.pickupComplement, 'Ap 3');
      expect(item.slots.first.weekday, Weekday.monday);
      expect(item.slots.first.leg, RouteLeg.outbound);
      expect(item.slots.first.shift, OperationShift.morning);
      expect(item.slots.first.pickupTime, const ClockTime(hour: 6, minute: 40));
      expect(item.slots.last.leg, RouteLeg.homebound);
    });

    test('reads the generated document', () {
      final document = ContractDto.fromJson(contractJson()).document!;

      expect(document.templateVersion, 1);
      expect(document.pdfSha256, startsWith('aa3c24bb'));
      expect(
        document.generatedAt,
        DateTime.utc(2026, 11, 28, 7, 54, 45, 996, 817),
      );
    });

    test('a ready document has the version to download', () {
      final document = ContractDto.fromJson(contractJson()).document!;

      expect(document.availability, ContractDocumentAvailability.ready);
      expect(document.readyVersion, document.pdfSha256);
    });

    for (final (status, availability) in [
      ('PENDING', ContractDocumentAvailability.pending),
      ('FAILED', ContractDocumentAvailability.failed),
      ('REGENERATING', ContractDocumentAvailability.unknown),
    ]) {
      test('a $status document has no hash to download', () {
        final document = ContractDto.fromJson(
          contractJson(document: documentJson(status: status, pdfSha256: null)),
        ).document!;

        expect(document.availability, availability);
        expect(document.pdfSha256, isNull);
        expect(document.readyVersion, isNull);
      });
    }

    test('a READY document without a hash is unknown', () {
      final document = ContractDto.fromJson(
        contractJson(document: documentJson(status: 'READY', pdfSha256: null)),
      ).document!;

      expect(document.availability, ContractDocumentAvailability.unknown);
      expect(document.readyVersion, isNull);
    });

    test('a contract of the admin has no document nor van', () {
      final contract = ContractDto.fromJson(
        contractJson(document: null, vehicleToken: null),
      );

      expect(contract.document, isNull);
      expect(contract.vehicleToken, isNull);
    });

    test('an unknown status is read as unknown, not as a failure', () {
      expect(
        ContractDto.fromJson(contractJson(status: 'RENEWED')).status,
        isNull,
      );
    });

    test('a contract without a token is unreadable', () {
      expect(
        () => ContractDto.fromJson({...contractJson(), 'token': null}),
        throwsFormatException,
      );
    });
  });

  group('a summary', () {
    test('reads the van, the items with their weekdays and the amounts', () {
      final summary = ContractSummaryDto.fromJson(contractSummaryJson());

      expect(summary.driverName, 'Helena Costa');
      expect(summary.vehicle!.plate, 'VAN3C45');
      expect(summary.vehicle!.model, 'Ducato Minibus');
      expect(summary.items.single.dependentName, 'Pedro Dias');
      expect(summary.items.single.weekdays, weekdaysMondayToFriday);
      expect(summary.totalAmountCents, 420000);
      expect(summary.installmentAmountCents, 42000);
      expect(summary.enrollmentFeeCents, 10000);
      expect(summary.dueDay, 5);
      expect(summary.startsOn, DateTime(2026, 12));
    });

    test('keeps the six clauses in the order of the back', () {
      final summary = ContractSummaryDto.fromJson(contractSummaryJson());

      expect(
        summary.clauses.map((clause) => clause.key),
        ContractClauseKey.values,
      );
      expect(summary.clauses.first.title, 'Parcelas');
      expect(summary.clauses.first.text, startsWith('As parcelas dividem'));
    });

    test('a clause of an unknown key is skipped', () {
      final json = contractSummaryJson();
      final summary = ContractSummaryDto.fromJson({
        ...json,
        'clauses': [
          {'key': 'ARBITRATION', 'title': 'Foro', 'text': 'Brasília.'},
          ...(json['clauses']! as List),
        ],
      });

      expect(summary.clauses, hasLength(6));
    });

    test('a summary without a reservation fee reads it as absent', () {
      expect(
        ContractSummaryDto.fromJson(contractSummaryJson(enrollmentFee: null))
            .enrollmentFeeCents,
        isNull,
      );
    });

    test('a summary without a van reads it as absent', () {
      expect(
        ContractSummaryDto.fromJson({...contractSummaryJson(), 'vehicle': null})
            .vehicle,
        isNull,
      );
    });
  });
}
