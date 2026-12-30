import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';

import '../../contracts/contracts_fixtures.dart';
import '../fixtures/client_vans_fixture.dart';

void main() {
  ClientVanStage stageOf(ClientVan van) => clientVanStageOf(van, testVansNow);

  ClientVan awaiting(
    SignatureStatus? status, {
    SignatureSendFailureCode? sendFailureCode,
    DateTime? deadlineAt,
    ContractDocumentAvailability document = ContractDocumentAvailability.ready,
  }) {
    return testVan(
      status: ContractStatus.awaitingSignatures,
      document: document,
      signature: TestContractSignature(
        status: status,
        sendFailureCode: sendFailureCode,
        deadlineAt: deadlineAt,
      ),
    );
  }

  test('a van without contract is still being negotiated', () {
    expect(stageOf(testNegotiatingVan()), ClientVanStage.negotiating);
  });

  test('a new quote after a closed contract is a negotiation again', () {
    expect(
      stageOf(testVan(status: ContractStatus.ended, hasOpenNegotiation: true)),
      ClientVanStage.negotiating,
    );
  });

  test('the status of the contract decides the stage', () {
    expect(stageOf(testVan()), ClientVanStage.inForce);
    expect(
      stageOf(testVan(status: ContractStatus.suspended)),
      ClientVanStage.suspended,
    );
    for (final status in [ContractStatus.ended, ContractStatus.terminated]) {
      expect(stageOf(testVan(status: status)), ClientVanStage.closed);
    }
  });

  test('a signed contract is in force from its first day', () {
    ClientVan signedFrom(DateTime startsOn) =>
        testVan(status: ContractStatus.signed, startsOn: startsOn);

    expect(stageOf(signedFrom(DateTime(2026, 10, 8))), ClientVanStage.upcoming);
    expect(stageOf(signedFrom(DateTime(2026, 10, 7))), ClientVanStage.inForce);
  });

  test('without a signature the contract is being prepared', () {
    expect(
      stageOf(testVan(status: ContractStatus.awaitingSignatures)),
      ClientVanStage.preparing,
    );
  });

  test('each step of the signature has its stage', () {
    expect(
      stageOf(awaiting(SignatureStatus.notSent)),
      ClientVanStage.preparing,
    );
    expect(
      stageOf(awaiting(SignatureStatus.awaitingClient)),
      ClientVanStage.yourSignature,
    );
    expect(
      stageOf(awaiting(SignatureStatus.awaitingDriver)),
      ClientVanStage.driverSignature,
    );
    expect(
      stageOf(awaiting(SignatureStatus.finishing)),
      ClientVanStage.finishing,
    );
    expect(stageOf(awaiting(SignatureStatus.signed)), ClientVanStage.finishing);
  });

  test('a missed deadline waits for the back to cancel the contract', () {
    expect(
      stageOf(
        awaiting(SignatureStatus.awaitingClient, deadlineAt: testVansNow),
      ),
      ClientVanStage.deadlinePassed,
    );
  });

  test('only the email of the family is a problem the family can fix', () {
    ClientVanStage failedWith(SignatureSendFailureCode code) =>
        stageOf(awaiting(SignatureStatus.sendFailed, sendFailureCode: code));

    expect(
      failedWith(SignatureSendFailureCode.invalidClientEmail),
      ClientVanStage.emailProblem,
    );
    expect(
      failedWith(SignatureSendFailureCode.invalidDriverEmail),
      ClientVanStage.blocked,
    );
    expect(
      failedWith(SignatureSendFailureCode.unknown),
      ClientVanStage.blocked,
    );
    expect(
      stageOf(
        awaiting(
          SignatureStatus.notSent,
          document: ContractDocumentAvailability.failed,
        ),
      ),
      ClientVanStage.blocked,
    );
  });

  test('the family has to act only on its signature and on its email', () {
    expect(ClientVanStage.values.where(needsFamilyAction), [
      ClientVanStage.emailProblem,
      ClientVanStage.yourSignature,
    ]);
  });
}
