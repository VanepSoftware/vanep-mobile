import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_blocked_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_builder.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt'));

  const client = ContractViewer.client;
  const driver = ContractViewer.driver;

  ContractBlockedCase? caseOf(
    TestContract contract, {
    ContractViewer viewer = client,
    ContractSigningPhase phase = ContractSigningPhase.none,
  }) => contractBlockedCaseOf(
    contract: contract,
    viewer: viewer,
    signingPhase: phase,
  );

  test('a contract on its way to be signed is not blocked', () {
    expect(caseOf(familyContract()), isNull);
    expect(caseOf(familyContract(signature: awaitingClient())), isNull);
    expect(
      caseOf(
        familyContract(
          status: ContractStatus.signed,
          signature: sendFailed(SignatureSendFailureCode.invalidClientEmail),
        ),
      ),
      isNull,
    );
  });

  test('signing not released holds only who still has to sign', () {
    ContractBlockedCase? caseOfStatus(SignatureStatus status) => caseOf(
      familyContract(signature: TestContractSignature(status: status)),
      phase: ContractSigningPhase.signingUnavailable,
    );

    for (final status in [
      SignatureStatus.notSent,
      SignatureStatus.awaitingClient,
      SignatureStatus.awaitingDriver,
    ]) {
      expect(caseOfStatus(status), ContractBlockedCase.signingUnavailable);
    }
    expect(caseOfStatus(SignatureStatus.finishing), isNull);
  });

  test('a document in an unknown state is read as failed', () {
    expect(
      caseOf(
        familyContract(
          document: const TestContractDocumentInfo(
            availability: ContractDocumentAvailability.unknown,
          ),
          signature: awaitingClient(),
        ),
      ),
      ContractBlockedCase.documentFailed,
    );
  });

  test('who has the problem depends on who looks', () {
    for (final (code, forClient, forDriver) in [
      (
        SignatureSendFailureCode.invalidClientEmail,
        ContractBlockedCase.yourEmailInvalid,
        ContractBlockedCase.otherPartyPending,
      ),
      (
        SignatureSendFailureCode.invalidDriverEmail,
        ContractBlockedCase.otherPartyPending,
        ContractBlockedCase.yourEmailInvalid,
      ),
      (
        SignatureSendFailureCode.invalidSignerEmail,
        ContractBlockedCase.yourEmailInvalid,
        ContractBlockedCase.yourEmailInvalid,
      ),
      (
        SignatureSendFailureCode.unknown,
        ContractBlockedCase.sendFailedTechnical,
        ContractBlockedCase.sendFailedTechnical,
      ),
    ]) {
      final contract = familyContract(signature: sendFailed(code));
      expect(caseOf(contract), forClient, reason: '$code');
      expect(caseOf(contract, viewer: driver), forDriver, reason: '$code');
    }
  });

  test('your email: change it, and the support', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(
          signature: sendFailed(SignatureSendFailureCode.invalidClientEmail),
        ),
      ),
    );

    expect(view.isClosable, isTrue);
    expect(view.hero?.title, 'Seu e-mail não foi aceito');
    expect(view.banner?.tone, VanepNoticeTone.attention);
    expect(view.banner?.title, 'Atualize seu e-mail no cadastro');
    expect(describeTimeline(view.timeline), [
      'Proposta aceita (done) 01/12',
      'Troque o e-mail (current)',
      'Você assina (upcoming)',
      'Motorista assina (upcoming)',
    ]);
    expect(describeRows(view.rows), ['Contrato em PDF']);
    expect(view.closing, ContractAction.refuse);
    expect(view.footer?.primary, ContractAction.openPersonalData);
    expect(view.footer?.secondary, ContractAction.talkToSupport);
  });

  test('the other party is told apart, and never blamed', () {
    final forClient = contractPageViewOf(
      pageInput(
        familyContract(
          signature: sendFailed(SignatureSendFailureCode.invalidDriverEmail),
        ),
      ),
    );
    final forDriver = contractPageViewOf(
      pageInput(
        familyContract(
          signature: sendFailed(SignatureSendFailureCode.invalidClientEmail),
        ),
        viewer: driver,
      ),
    );

    expect(forClient.hero?.title, 'Assinatura pausada');
    expect(forClient.banner?.title, 'Falta um ajuste no cadastro do motorista');
    expect(
      describeTimeline(forClient.timeline)[1],
      'Motorista corrige o cadastro (current)',
    );
    expect(
      forDriver.banner?.title,
      'Falta um ajuste no cadastro do responsável',
    );
    expect(describeTimeline(forDriver.timeline), [
      'Proposta aceita (done) 01/12',
      'Responsável corrige o cadastro (current)',
      'Responsável assina (upcoming)',
      'Você assina (upcoming)',
    ]);
    expect(forDriver.footer?.primary, ContractAction.refresh);
    expect(forClient.closing, ContractAction.refuse);
    expect(forDriver.closing, ContractAction.refuse);
  });

  test('a failure to send is with the team', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(signature: sendFailed(SignatureSendFailureCode.unknown)),
      ),
    );

    expect(view.hero?.title, 'O contrato não foi enviado');
    expect(view.banner?.tone, VanepNoticeTone.info);
    expect(
      describeTimeline(view.timeline)[1],
      'Envio para assinatura (current)',
    );
    expect(view.footer?.primary, ContractAction.refresh);
  });

  test('a document that failed has no PDF and is not refused', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(
          document: const TestContractDocumentInfo.failed(),
          signature: const TestContractSignature(
            status: SignatureStatus.notSent,
          ),
        ),
      ),
    );

    expect(view.hero?.title, 'O contrato não foi gerado');
    expect(describeTimeline(view.timeline)[1], 'Contrato não gerado (failed)');
    expect(view.rows, isEmpty);
    expect(view.closing, isNull);
  });

  test('signing not released asks for nothing and keeps what was signed', () {
    final before = contractPageViewOf(
      pageInput(
        familyContract(
          signature: awaitingClient(),
          document: TestContractDocumentInfo(
            generatedAt: DateTime(2026, 12, 1, 14),
          ),
        ),
        phase: ContractSigningPhase.signingUnavailable,
      ),
    );
    final after = contractPageViewOf(
      pageInput(
        familyContract(signature: awaitingDriver()),
        viewer: driver,
        phase: ContractSigningPhase.signingUnavailable,
      ),
    );

    expect(before.hero?.title, 'Assinatura ainda não liberada');
    expect(before.banner?.tone, VanepNoticeTone.info);
    expect(before.banner?.title, 'Você não precisa fazer nada agora');
    expect(
      before.banner?.message,
      'Avisaremos quando o contrato estiver pronto para assinar.',
    );
    expect(describeTimeline(before.timeline), [
      'Proposta aceita (done) 01/12',
      'Contrato pronto (done) 01/12',
      'Assinatura liberada (current)',
      'Você assina (upcoming)',
      'Motorista assina (upcoming)',
    ]);
    expect(describeTimeline(after.timeline), [
      'Proposta aceita (done) 01/12',
      'Responsável assinou (done) 02/12',
      'Assinatura liberada (current)',
      'Você assina (upcoming)',
    ]);
    expect(before.closing, isNull);
  });
}
