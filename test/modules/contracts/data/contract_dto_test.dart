import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/contract_summary_dto.dart';
import 'package:vanep_mobile/modules/contracts/data/dtos/signature_link_dto.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_clause_key.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../../../core/data/postal_address_json_fixture.dart';
import '../contracts_json_fixtures.dart';

void main() {
  test('without a display name the contract shows the driver name', () {
    final json = contractJson()..remove('driverDisplayName');

    final contract = ContractDto.fromJson(json);

    expect(contract.driverDisplayName, contract.driverName);
  });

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

    test('reads the van the driver picked', () {
      final vehicle = ContractDto.fromJson(contractJson()).vehicle!;

      expect(vehicle.plate, 'SDF4E21');
      expect(vehicle.brand, 'Mercedes-Benz');
      expect(vehicle.model, 'Sprinter 415');
      expect(vehicle.manufactureYear, 2019);
      expect(vehicle.color, 'Branca');
      expect(vehicle.photoFrontUrl, '/api/vehicles/photos/front.jpg');
      expect(vehicle.photoSideUrl, isNull);
    });

    test('a van without its year still reads', () {
      final json = contractJson(
        vehicle: {...contractVehicleJson}..remove('manufactureYear'),
      );

      expect(ContractDto.fromJson(json).vehicle!.manufactureYear, isNull);
    });

    test('reads the phone of the client only when the back sends it', () {
      expect(ContractDto.fromJson(contractJson()).clientPhone, isNull);
      expect(
        ContractDto.fromJson(contractJson(clientPhone: '61998765432'))
            .clientPhone,
        '61998765432',
      );
    });

    test('has no van while the driver did not pick one', () {
      expect(ContractDto.fromJson(contractJson(vehicle: null)).vehicle, isNull);
    });

    test('reads the moment it closed only after it closed', () {
      expect(ContractDto.fromJson(contractJson()).closedAt, isNull);
      expect(
        ContractDto.fromJson(
          contractJson(status: 'TERMINATED', closedAt: '2026-12-10T15:00:00Z'),
        ).closedAt,
        DateTime.utc(2026, 12, 10, 15),
      );
    });

    test('reads the party tokens and the moment of the acceptance', () {
      final contract = ContractDto.fromJson(contractJson());

      expect(contract.clientToken, 'c42b68bd9f844054ac3c137b8');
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
      expect(item.token, '752d8c74324542ee8e760e968');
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

  group('a signature', () {
    test('reads the turn of the client with the deadline', () {
      final signature = ContractDto.fromJson(contractJson()).signature!;

      expect(signature.status, SignatureStatus.awaitingClient);
      expect(signature.sendFailureCode, isNull);
      expect(signature.sentAt, DateTime.utc(2026, 12, 3, 13, 10, 2, 418));
      expect(signature.clientSignedAt, isNull);
      expect(signature.driverSignedAt, isNull);
      expect(signature.deadlineAt, DateTime.utc(2026, 12, 5, 13, 10, 2, 418));
      expect(signature.signedPdfSha256, isNull);
      expect(signature.cancelReason, isNull);
      expect(signature.refusalReason, isNull);
    });

    test('reads the turn of the driver after the client signed', () {
      final signature = ContractDto.fromJson(
        contractJson(
          signature: {
            ...awaitingClientSignatureJson,
            'status': 'AWAITING_DRIVER',
            'clientSignedAt': '2026-12-03T18:10:44.120Z',
            'deadlineAt': '2026-12-05T18:10:44.120Z',
          },
        ),
      ).signature!;

      expect(signature.status, SignatureStatus.awaitingDriver);
      expect(
        signature.clientSignedAt,
        DateTime.utc(2026, 12, 3, 18, 10, 44, 120),
      );
      expect(signature.deadlineAt, DateTime.utc(2026, 12, 5, 18, 10, 44, 120));
    });

    test('reads both signatures and the hash of the signed file', () {
      final signature = ContractDto.fromJson(
        contractJson(signature: signedSignatureJson),
      ).signature!;

      expect(signature.status, SignatureStatus.signed);
      expect(
        signature.driverSignedAt,
        DateTime.utc(2026, 12, 4, 11, 42, 9, 731),
      );
      expect(signature.deadlineAt, isNull);
      expect(signature.signedPdfSha256, startsWith('5f1d3c0e'));
    });

    test('reads every status of the back', () {
      const statuses = {
        'NOT_SENT': SignatureStatus.notSent,
        'SEND_FAILED': SignatureStatus.sendFailed,
        'AWAITING_CLIENT': SignatureStatus.awaitingClient,
        'AWAITING_DRIVER': SignatureStatus.awaitingDriver,
        'FINISHING': SignatureStatus.finishing,
        'SIGNED': SignatureStatus.signed,
        'CANCELLED': SignatureStatus.cancelled,
      };
      for (final MapEntry(:key, :value) in statuses.entries) {
        final signature = ContractDto.fromJson(
          contractJson(
            signature: {...awaitingClientSignatureJson, 'status': key},
          ),
        ).signature!;
        expect(signature.status, value, reason: key);
      }
    });

    test(
      'reads send failed with each email failure code and null deadline',
      () {
        const codes = {
          'INVALID_CLIENT_EMAIL': SignatureSendFailureCode.invalidClientEmail,
          'INVALID_DRIVER_EMAIL': SignatureSendFailureCode.invalidDriverEmail,
          'INVALID_SIGNER_EMAIL': SignatureSendFailureCode.invalidSignerEmail,
        };
        for (final MapEntry(:key, :value) in codes.entries) {
          final signature = ContractDto.fromJson(
            contractJson(
              signature: {
                ...sendFailedInvalidEmailSignatureJson,
                'sendFailureCode': key,
              },
            ),
          ).signature!;

          expect(signature.status, SignatureStatus.sendFailed, reason: key);
          expect(signature.sendFailureCode, value, reason: key);
          expect(signature.deadlineAt, isNull, reason: key);
        }
      },
    );

    test('reads send failed with null or unknown sendFailureCode', () {
      final generic = ContractDto.fromJson(
        contractJson(signature: sendFailedGenericSignatureJson),
      ).signature!;
      final unknown = ContractDto.fromJson(
        contractJson(
          signature: {
            ...sendFailedGenericSignatureJson,
            'sendFailureCode': 'NEW_PROVIDER_ERROR',
          },
        ),
      ).signature!;

      expect(generic.status, SignatureStatus.sendFailed);
      expect(generic.sendFailureCode, isNull);
      expect(unknown.sendFailureCode, SignatureSendFailureCode.unknown);
    });

    test('reads the reasons of a refused contract', () {
      final signature = ContractDto.fromJson(
        contractJson(
          signature: {
            ...awaitingClientSignatureJson,
            'status': 'CANCELLED',
            'deadlineAt': null,
            'cancelReason': 'CLIENT_REFUSED',
            'refusalReason': 'FOUND_ANOTHER_TRANSPORT',
          },
        ),
      ).signature!;

      expect(signature.cancelReason, ContractCancelReason.clientRefused);
      expect(
        signature.refusalReason,
        ContractRefusalReason.foundAnotherTransport,
      );
    });

    test('an empty signed hash is read as absent', () {
      final signature = ContractDto.fromJson(
        contractJson(
          signature: {...signedSignatureJson, 'signedPdfSha256': ''},
        ),
      ).signature!;

      expect(signature.signedPdfSha256, isNull);
    });

    test('unknown values of the back are read as unknown', () {
      final contract = ContractDto.fromJson(
        contractJson(
          signature: {
            ...awaitingClientSignatureJson,
            'status': 'ON_HOLD',
            'cancelReason': 'LEGAL_HOLD',
            'refusalReason': 'MOVED_ABROAD',
          },
        ),
      );

      expect(contract.signature!.status, isNull);
      expect(contract.signature!.cancelReason, isNull);
      expect(contract.signature!.refusalReason, isNull);
      expect(contract.clientName, 'Fernanda Dias');
    });

    test('a contract made by the admin has no signature', () {
      expect(
        ContractDto.fromJson(contractJson(signature: null)).signature,
        isNull,
      );
    });
  });

  group('a signature link', () {
    test('reads the address and the deadline', () {
      final link = SignatureLinkDto.fromJson({
        'url': 'https://painel.autentique.com.br/assinar/abc123',
        'deadlineAt': '2026-12-05T13:10:02.418Z',
      });

      expect(
        link.url,
        Uri.parse('https://painel.autentique.com.br/assinar/abc123'),
      );
      expect(link.deadlineAt, DateTime.utc(2026, 12, 5, 13, 10, 2, 418));
    });

    test('a link without a deadline reads it as absent', () {
      final link = SignatureLinkDto.fromJson({
        'url': 'https://painel.autentique.com.br/assinar/abc123',
        'deadlineAt': null,
      });

      expect(link.deadlineAt, isNull);
    });

    test('a link that is not a web address is unreadable', () {
      for (final url in [
        null,
        '',
        'javascript:alert(1)',
        'not a url',
        'http://painel.autentique.com.br/assinar/abc',
        'ftp://painel.autentique.com.br/x',
        'https://',
        '//painel.autentique.com.br/assinar/abc',
      ]) {
        expect(
          () => SignatureLinkDto.fromJson({'url': url}),
          throwsFormatException,
          reason: '$url',
        );
      }
    });
  });

  group('a summary', () {
    test('reads the items with their weekdays and the amounts', () {
      final summary = ContractSummaryDto.fromJson(contractSummaryJson());

      expect(summary.driverName, 'Helena Costa');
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
  });

  group('the student detail fields', () {
    test('reads the age, the school address, the UF and the wait', () {
      final item = contractItemJson();
      item.addAll({
        'dependentAge': 8,
        'schoolAddress': addressJson(),
        'pickupStateUf': 'SP',
      });
      final json = contractJson(items: [item]);
      json['driverWaitToleranceMinutes'] = 10;

      final contract = ContractDto.fromJson(json);
      final read = contract.items.single;

      expect(contract.driverWaitToleranceMinutes, 10);
      expect(read.dependentAge, 8);
      expect(read.schoolAddress?.street, 'QNL 22');
      expect(read.pickupStateUf, 'SP');
    });

    test('a contract from before the fields reads them as absent', () {
      final contract = ContractDto.fromJson(
        contractJson(items: [contractItemJson()]),
      );

      expect(contract.driverWaitToleranceMinutes, isNull);
      expect(contract.items.single.dependentAge, isNull);
      expect(contract.items.single.schoolAddress, isNull);
      expect(contract.items.single.pickupStateUf, isNull);
    });
  });
}
