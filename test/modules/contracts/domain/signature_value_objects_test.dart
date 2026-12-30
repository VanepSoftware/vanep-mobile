import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/failures/contract_refusal_failure.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_link.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

void main() {
  test('reads each signature status of the back', () {
    expect(
      [
        'NOT_SENT',
        'SEND_FAILED',
        'AWAITING_CLIENT',
        'AWAITING_DRIVER',
        'FINISHING',
        'SIGNED',
        'CANCELLED',
      ].map(SignatureStatus.fromApi),
      SignatureStatus.values,
    );
  });

  test('an unknown or missing signature status is not read', () {
    expect(SignatureStatus.fromApi('ON_HOLD'), isNull);
    expect(SignatureStatus.fromApi(null), isNull);
  });

  group('SignatureSendFailureCode', () {
    test('reads each email failure code of the back', () {
      expect(
        SignatureSendFailureCode.fromApi('INVALID_CLIENT_EMAIL'),
        SignatureSendFailureCode.invalidClientEmail,
      );
      expect(
        SignatureSendFailureCode.fromApi('INVALID_DRIVER_EMAIL'),
        SignatureSendFailureCode.invalidDriverEmail,
      );
      expect(
        SignatureSendFailureCode.fromApi('INVALID_SIGNER_EMAIL'),
        SignatureSendFailureCode.invalidSignerEmail,
      );
      expect(
        SignatureSendFailureCode.fromApi(' invalid_client_email '),
        SignatureSendFailureCode.invalidClientEmail,
      );
    });

    test('an unknown non-empty code falls back to unknown', () {
      expect(
        SignatureSendFailureCode.fromApi('PROVIDER_TIMEOUT'),
        SignatureSendFailureCode.unknown,
      );
    });

    test('null, empty or non-string is read as absent', () {
      expect(SignatureSendFailureCode.fromApi(null), isNull);
      expect(SignatureSendFailureCode.fromApi(''), isNull);
      expect(SignatureSendFailureCode.fromApi('   '), isNull);
      expect(SignatureSendFailureCode.fromApi(42), isNull);
    });
  });

  test('reads each cancel reason of the back', () {
    expect(
      [
        'CLIENT_REFUSED',
        'DRIVER_REFUSED',
        'SIGNATURE_EXPIRED',
        'SLOT_TAKEN',
        'CONTRACTED_ELSEWHERE',
        'ADMIN_CANCELLED',
      ].map(ContractCancelReason.fromApi),
      ContractCancelReason.values,
    );
    expect(ContractCancelReason.fromApi('REGRET'), isNull);
  });

  test('reads each refusal reason of the back', () {
    expect(
      [
        'FOUND_ANOTHER_TRANSPORT',
        'NO_LONGER_NEEDED',
        'DISAGREE_WITH_TERMS',
        'NO_SEATS',
        'CANNOT_SERVE_ROUTE',
        'WRONG_CONTRACT_DATA',
        'OTHER',
      ].map(ContractRefusalReason.fromApi),
      ContractRefusalReason.values,
    );
    expect(ContractRefusalReason.fromApi('TOO_EXPENSIVE'), isNull);
  });

  test('each refusal reason keeps the api name of the back', () {
    for (final reason in ContractRefusalReason.values) {
      expect(ContractRefusalReason.fromApi(reason.apiName), reason);
    }
  });

  group('who may use each refusal reason, as in the back', () {
    const allowed = {
      ContractRefusalReason.foundAnotherTransport: {ContractViewer.client},
      ContractRefusalReason.noLongerNeeded: {ContractViewer.client},
      ContractRefusalReason.disagreeWithTerms: {ContractViewer.client},
      ContractRefusalReason.noSeats: {ContractViewer.driver},
      ContractRefusalReason.cannotServeRoute: {ContractViewer.driver},
      ContractRefusalReason.wrongContractData: {
        ContractViewer.client,
        ContractViewer.driver,
      },
      ContractRefusalReason.other: {
        ContractViewer.client,
        ContractViewer.driver,
      },
    };
    for (final entry in allowed.entries) {
      for (final viewer in ContractViewer.values) {
        test('${entry.key.name} for ${viewer.name}', () {
          expect(entry.key.isAllowedFor(viewer), entry.value.contains(viewer));
        });
      }
    }
  });

  test('the client reasons come in the order of the sheet', () {
    expect(ContractRefusalReason.reasonsFor(ContractViewer.client), [
      ContractRefusalReason.foundAnotherTransport,
      ContractRefusalReason.noLongerNeeded,
      ContractRefusalReason.disagreeWithTerms,
      ContractRefusalReason.wrongContractData,
      ContractRefusalReason.other,
    ]);
  });

  test('the driver reasons come in the order of the sheet', () {
    expect(ContractRefusalReason.reasonsFor(ContractViewer.driver), [
      ContractRefusalReason.noSeats,
      ContractRefusalReason.cannotServeRoute,
      ContractRefusalReason.wrongContractData,
      ContractRefusalReason.other,
    ]);
  });

  group('ContractRefusal', () {
    test('a listed reason does not carry the note', () {
      final refusal = buildContractRefusal(
        ContractRefusalReason.foundAnotherTransport,
        note: 'ignored',
      ).valueOrNull;

      expect(refusal?.reason, ContractRefusalReason.foundAnotherTransport);
      expect(refusal?.note, isNull);
    });

    test('other carries the note without the spaces at the ends', () {
      final refusal = buildContractRefusal(
        ContractRefusalReason.other,
        note: '  A rota mudou  ',
      ).valueOrNull;

      expect(refusal?.note, 'A rota mudou');
    });

    test('other without a note is refused', () {
      expect(
        buildContractRefusal(
          ContractRefusalReason.other,
          note: '   ',
        ).errorOrNull,
        ContractRefusalFailure.noteRequired,
      );
      expect(
        buildContractRefusal(ContractRefusalReason.other).errorOrNull,
        ContractRefusalFailure.noteRequired,
      );
    });

    test('other with more than 280 characters is refused', () {
      expect(
        buildContractRefusal(
          ContractRefusalReason.other,
          note: 'a' * (contractRefusalNoteMaxLength + 1),
        ).errorOrNull,
        ContractRefusalFailure.noteTooLong,
      );
      expect(
        buildContractRefusal(
          ContractRefusalReason.other,
          note: 'a' * contractRefusalNoteMaxLength,
        ).isOk,
        isTrue,
      );
    });
  });

  test('a refusal is equal by its reason and note', () {
    expect(
      const ContractRefusal(ContractRefusalReason.other, note: 'a'),
      const ContractRefusal(ContractRefusalReason.other, note: 'a'),
    );
    expect(
      const ContractRefusal(ContractRefusalReason.other, note: 'a'),
      isNot(const ContractRefusal(ContractRefusalReason.other, note: 'b')),
    );
  });

  test('a signature link is equal by its url and deadline', () {
    final deadline = DateTime.utc(2026, 12, 5, 18, 10);
    expect(
      SignatureLink(
        url: Uri.parse('https://sign.example/a'),
        deadlineAt: deadline,
      ),
      SignatureLink(
        url: Uri.parse('https://sign.example/a'),
        deadlineAt: deadline,
      ),
    );
  });
}
