import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../contracts_fixtures.dart';

void main() {
  final clientSignedAt = DateTime.utc(2026, 12, 3, 18, 10);
  final driverSignedAt = DateTime.utc(2026, 12, 4, 11, 42);

  group('signatureTurnOf', () {
    test('the client signs first and the driver after', () {
      expect(
        signatureTurnOf(
          const TestContractSignature(status: SignatureStatus.awaitingClient),
        ),
        ContractViewer.client,
      );
      expect(
        signatureTurnOf(
          TestContractSignature(
            status: SignatureStatus.awaitingDriver,
            clientSignedAt: clientSignedAt,
          ),
        ),
        ContractViewer.driver,
      );
    });

    test('no one has the turn outside the two awaiting states', () {
      for (final status in [
        SignatureStatus.notSent,
        SignatureStatus.sendFailed,
        SignatureStatus.finishing,
        SignatureStatus.signed,
        SignatureStatus.cancelled,
        null,
      ]) {
        expect(signatureTurnOf(TestContractSignature(status: status)), isNull);
      }
    });
  });

  test('signatureTurnOfStatus reads the turn from the status alone', () {
    expect(
      {
        for (final status in [...SignatureStatus.values, null])
          status: signatureTurnOfStatus(status),
      },
      {
        SignatureStatus.notSent: null,
        SignatureStatus.sendFailed: null,
        SignatureStatus.awaitingClient: ContractViewer.client,
        SignatureStatus.awaitingDriver: ContractViewer.driver,
        SignatureStatus.finishing: null,
        SignatureStatus.signed: null,
        SignatureStatus.cancelled: null,
        null: null,
      },
    );
  });

  test('isViewerTurn is true only for the party of the turn', () {
    const awaitingClient = TestContractSignature(
      status: SignatureStatus.awaitingClient,
    );
    expect(isViewerTurn(awaitingClient, ContractViewer.client), isTrue);
    expect(isViewerTurn(awaitingClient, ContractViewer.driver), isFalse);
  });

  test('hasSignatureSendFailed is true only for sendFailed', () {
    expect(
      hasSignatureSendFailed(
        const TestContractSignature(status: SignatureStatus.sendFailed),
      ),
      isTrue,
    );
    expect(
      hasSignatureSendFailed(
        const TestContractSignature(status: SignatureStatus.notSent),
      ),
      isFalse,
    );
    expect(hasSignatureSendFailed(null), isFalse);
  });

  group('signatureSendFailureScopeOf', () {
    test('identifies when the viewer email failed', () {
      expect(
        signatureSendFailureScopeOf(
          const TestContractSignature(
            status: SignatureStatus.sendFailed,
            sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
          ),
          ContractViewer.client,
        ),
        SignatureSendFailureScope.viewerEmail,
      );
      expect(
        signatureSendFailureScopeOf(
          const TestContractSignature(
            status: SignatureStatus.sendFailed,
            sendFailureCode: SignatureSendFailureCode.invalidDriverEmail,
          ),
          ContractViewer.driver,
        ),
        SignatureSendFailureScope.viewerEmail,
      );
    });

    test('identifies when the other party email failed', () {
      expect(
        signatureSendFailureScopeOf(
          const TestContractSignature(
            status: SignatureStatus.sendFailed,
            sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
          ),
          ContractViewer.driver,
        ),
        SignatureSendFailureScope.otherParty,
      );
      expect(
        signatureSendFailureScopeOf(
          const TestContractSignature(
            status: SignatureStatus.sendFailed,
            sendFailureCode: SignatureSendFailureCode.invalidDriverEmail,
          ),
          ContractViewer.client,
        ),
        SignatureSendFailureScope.otherParty,
      );
    });

    test('treats both-emails failure as viewerEmail for both parties', () {
      const signature = TestContractSignature(
        status: SignatureStatus.sendFailed,
        sendFailureCode: SignatureSendFailureCode.invalidSignerEmail,
      );
      expect(
        signatureSendFailureScopeOf(signature, ContractViewer.client),
        SignatureSendFailureScope.viewerEmail,
      );
      expect(
        signatureSendFailureScopeOf(signature, ContractViewer.driver),
        SignatureSendFailureScope.viewerEmail,
      );
    });

    test('treats unknown or absent code as technical', () {
      for (final code in [SignatureSendFailureCode.unknown, null]) {
        for (final viewer in ContractViewer.values) {
          expect(
            signatureSendFailureScopeOf(
              TestContractSignature(
                status: SignatureStatus.sendFailed,
                sendFailureCode: code,
              ),
              viewer,
            ),
            SignatureSendFailureScope.technical,
          );
        }
      }
    });

    test('returns null outside sendFailed even with a failure code', () {
      for (final status in [
        SignatureStatus.notSent,
        SignatureStatus.awaitingClient,
        SignatureStatus.awaitingDriver,
        SignatureStatus.finishing,
        SignatureStatus.signed,
        SignatureStatus.cancelled,
        null,
      ]) {
        for (final viewer in ContractViewer.values) {
          expect(
            signatureSendFailureScopeOf(
              TestContractSignature(
                status: status,
                sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
              ),
              viewer,
            ),
            isNull,
            reason: '$status $viewer',
          );
        }
      }
    });
  });

  test('hasViewerSigned reads the signing time of the viewer', () {
    final signature = TestContractSignature(
      status: SignatureStatus.awaitingDriver,
      clientSignedAt: clientSignedAt,
    );
    expect(hasViewerSigned(signature, ContractViewer.client), isTrue);
    expect(hasViewerSigned(signature, ContractViewer.driver), isFalse);
    expect(
      hasViewerSigned(
        TestContractSignature(
          status: SignatureStatus.finishing,
          clientSignedAt: clientSignedAt,
          driverSignedAt: driverSignedAt,
        ),
        ContractViewer.driver,
      ),
      isTrue,
    );
  });

  group('canViewerRefuse', () {
    test('before signing, in any open state, both parties refuse', () {
      for (final status in [
        SignatureStatus.notSent,
        SignatureStatus.sendFailed,
        SignatureStatus.awaitingClient,
      ]) {
        for (final viewer in ContractViewer.values) {
          expect(
            canViewerRefuse(TestContractSignature(status: status), viewer),
            isTrue,
          );
        }
      }
    });

    test('only the client signed: client cannot refuse, driver still can', () {
      final signature = TestContractSignature(
        status: SignatureStatus.awaitingDriver,
        clientSignedAt: clientSignedAt,
      );
      expect(canViewerRefuse(signature, ContractViewer.client), isFalse);
      expect(canViewerRefuse(signature, ContractViewer.driver), isTrue);
    });

    test('once both signed, neither party can refuse', () {
      for (final status in [
        SignatureStatus.awaitingDriver,
        SignatureStatus.finishing,
        SignatureStatus.signed,
      ]) {
        final signature = TestContractSignature(
          status: status,
          clientSignedAt: clientSignedAt,
          driverSignedAt: driverSignedAt,
        );
        for (final viewer in ContractViewer.values) {
          expect(
            canViewerRefuse(signature, viewer),
            isFalse,
            reason: '$status $viewer',
          );
        }
      }
    });

    test(
      'the driver refuses before the turn and the client not after signing',
      () {
        final awaitingDriver = TestContractSignature(
          status: SignatureStatus.awaitingDriver,
          clientSignedAt: clientSignedAt,
        );
        expect(canViewerRefuse(awaitingDriver, ContractViewer.driver), isTrue);
        expect(canViewerRefuse(awaitingDriver, ContractViewer.client), isFalse);
      },
    );

    test('no one refuses once both signed or the contract fell', () {
      for (final status in [
        SignatureStatus.finishing,
        SignatureStatus.signed,
        SignatureStatus.cancelled,
        null,
      ]) {
        for (final viewer in ContractViewer.values) {
          expect(
            canViewerRefuse(TestContractSignature(status: status), viewer),
            isFalse,
          );
        }
      }
    });
  });

  group('missedDeadlineParty', () {
    test('the client when the client never signed', () {
      expect(
        missedDeadlineParty(
          const TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.signatureExpired,
          ),
        ),
        ContractViewer.client,
      );
    });

    test('the driver once the client signed', () {
      expect(
        missedDeadlineParty(
          TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.signatureExpired,
            clientSignedAt: clientSignedAt,
          ),
        ),
        ContractViewer.driver,
      );
    });

    test('no one outside an expired signature', () {
      expect(
        missedDeadlineParty(
          const TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.adminCancelled,
          ),
        ),
        isNull,
      );
      expect(
        missedDeadlineParty(
          const TestContractSignature(status: SignatureStatus.awaitingClient),
        ),
        isNull,
      );
      expect(
        missedDeadlineParty(
          TestContractSignature(
            status: SignatureStatus.awaitingDriver,
            clientSignedAt: clientSignedAt,
          ),
        ),
        isNull,
      );
    });
  });

  group('wasCancelledAfterSigning', () {
    test('the team cancelled a contract both parties had signed', () {
      expect(
        wasCancelledAfterSigning(
          TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.adminCancelled,
            clientSignedAt: clientSignedAt,
            driverSignedAt: driverSignedAt,
          ),
        ),
        isTrue,
      );
    });

    test('a taken slot with both signatures is not it', () {
      expect(
        wasCancelledAfterSigning(
          TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.slotTaken,
            clientSignedAt: clientSignedAt,
            driverSignedAt: driverSignedAt,
          ),
        ),
        isFalse,
      );
    });

    test('the team cancelling before the driver signed is not it', () {
      expect(
        wasCancelledAfterSigning(
          TestContractSignature(
            status: SignatureStatus.cancelled,
            cancelReason: ContractCancelReason.adminCancelled,
            clientSignedAt: clientSignedAt,
          ),
        ),
        isFalse,
      );
    });
  });

  group('hasTurnDeadlinePassed', () {
    final deadline = DateTime.utc(2026, 12, 5, 18, 10);

    test('is true from the deadline of the party of the turn on', () {
      final signature = TestContractSignature(deadlineAt: deadline);

      expect(
        hasTurnDeadlinePassed(
          signature,
          deadline.subtract(const Duration(seconds: 1)),
        ),
        isFalse,
      );
      expect(hasTurnDeadlinePassed(signature, deadline), isTrue);
      expect(
        hasTurnDeadlinePassed(
          signature,
          deadline.add(const Duration(hours: 1)),
        ),
        isTrue,
      );
    });

    test('is false without a turn or without a deadline', () {
      final after = deadline.add(const Duration(hours: 1));

      expect(
        hasTurnDeadlinePassed(const TestContractSignature(), after),
        isFalse,
      );
      expect(
        hasTurnDeadlinePassed(
          TestContractSignature(
            status: SignatureStatus.finishing,
            deadlineAt: deadline,
          ),
          after,
        ),
        isFalse,
      );
    });
  });
}
