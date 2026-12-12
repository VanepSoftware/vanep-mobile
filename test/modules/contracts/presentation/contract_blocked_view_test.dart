import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_blocked_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';

import '../contracts_fixtures.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  final createdAt = DateTime(2026, 12, 5, 14, 20);
  final preparedAt = DateTime(2026, 12, 5, 14, 35);
  final clientSignedAt = DateTime(2026, 12, 5, 15, 10);

  TestContract contractOf({
    ContractStatus status = ContractStatus.awaitingSignatures,
    SignatureStatus? signatureStatus = SignatureStatus.notSent,
    SignatureSendFailureCode? sendFailureCode,
    DateTime? clientSignedAt,
    ContractDocumentInfo? document,
    bool hasDocument = true,
    bool hasSignature = true,
  }) {
    return TestContract(
      status: status,
      createdAt: createdAt,
      document: hasDocument
          ? (document ?? TestContractDocumentInfo(generatedAt: preparedAt))
          : null,
      signature: hasSignature
          ? TestContractSignature(
              status: signatureStatus,
              sendFailureCode: sendFailureCode,
              clientSignedAt: clientSignedAt,
            )
          : null,
    );
  }

  ContractBlockedView? viewOf(
    Contract contract,
    ContractViewer viewer, {
    ContractSigningPhase signingPhase = ContractSigningPhase.none,
  }) {
    return contractBlockedViewOf(
      l10n,
      contract: contract,
      viewer: viewer,
      signingPhase: signingPhase,
    );
  }

  group('when the blocked screen does not apply', () {
    test('returns null outside awaitingSignatures or without signature', () {
      expect(
        viewOf(
          contractOf(
            hasSignature: false,
            document: const TestContractDocumentInfo.failed(),
          ),
          ContractViewer.client,
        ),
        isNull,
      );
      expect(
        viewOf(
          contractOf(
            status: ContractStatus.cancelled,
            signatureStatus: SignatureStatus.cancelled,
          ),
          ContractViewer.client,
        ),
        isNull,
      );
      expect(
        viewOf(
          contractOf(
            status: ContractStatus.signed,
            signatureStatus: SignatureStatus.signed,
          ),
          ContractViewer.client,
        ),
        isNull,
      );
      expect(
        viewOf(
          contractOf(signatureStatus: SignatureStatus.awaitingClient),
          ContractViewer.client,
        ),
        isNull,
      );
      expect(
        viewOf(
          contractOf(signatureStatus: SignatureStatus.notSent),
          ContractViewer.client,
          signingPhase: ContractSigningPhase.preparing,
        ),
        isNull,
      );
    });
  });

  group('yourEmailInvalid', () {
    test('shows honest email guidance, resolution steps, personal data and support for client', () {
      final view = viewOf(
        contractOf(
          signatureStatus: SignatureStatus.sendFailed,
          sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
        ),
        ContractViewer.client,
      )!;

      expect(view.blockedCase, ContractBlockedCase.yourEmailInvalid);
      expect(view.title, 'Não foi possível enviar para assinatura');
      expect(
        view.subtitle,
        'Precisamos de um ajuste no seu e-mail cadastrado para liberar o '
        'contrato.',
      );
      expect(
        view.banner,
        const ContractBlockedBannerView(
          tone: ContractBlockedBannerTone.attention,
          title: 'Atualize seu e-mail no cadastro',
          message:
              'O e-mail usado no envio deste contrato não é aceito para '
              'assinar contratos na Vanep. Confira ou atualize em Dados '
              'pessoais e fale com o suporte para reenviar.',
        ),
      );
      expect(view.timelineTitle, 'Como resolver');
      expect(view.lines, const [
        ContractTimelineLineView(
          label: 'Aceite da proposta',
          state: ContractTimelineStepState.done,
          detail: '05/12 às 14:20',
        ),
        ContractTimelineLineView(
          label: 'Atualizar e-mail em Dados pessoais',
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: 'Falar com o suporte Vanep',
          state: ContractTimelineStepState.upcoming,
        ),
        ContractTimelineLineView(
          label: 'Assinatura do contrato',
          state: ContractTimelineStepState.upcoming,
        ),
      ]);
      expect(view.showsRefuse, isTrue);
      expect(view.actions, const [
        ContractBlockedAction.openPersonalData,
        ContractBlockedAction.talkToVanep,
      ]);
    });

    test('applies to driver when invalidDriverEmail', () {
      final view = viewOf(
        contractOf(
          signatureStatus: SignatureStatus.sendFailed,
          sendFailureCode: SignatureSendFailureCode.invalidDriverEmail,
        ),
        ContractViewer.driver,
      )!;

      expect(view.blockedCase, ContractBlockedCase.yourEmailInvalid);
      expect(
        view.banner!.message,
        'O e-mail usado no envio deste contrato não é aceito para assinar '
        'contratos na Vanep. Confira ou atualize em Dados pessoais e fale com '
        'o suporte para reenviar.',
      );
    });

    test('INVALID_SIGNER_EMAIL maps to yourEmailInvalid for both parties', () {
      final contract = contractOf(
        signatureStatus: SignatureStatus.sendFailed,
        sendFailureCode: SignatureSendFailureCode.invalidSignerEmail,
      );
      for (final viewer in ContractViewer.values) {
        expect(
          viewOf(contract, viewer)!.blockedCase,
          ContractBlockedCase.yourEmailInvalid,
        );
      }
    });
  });

  group('otherPartyPending', () {
    test('is identical for client and driver without exposing the other party', () {
      final clientView = viewOf(
        contractOf(
          signatureStatus: SignatureStatus.sendFailed,
          sendFailureCode: SignatureSendFailureCode.invalidDriverEmail,
        ),
        ContractViewer.client,
      )!;
      final driverView = viewOf(
        contractOf(
          signatureStatus: SignatureStatus.sendFailed,
          sendFailureCode: SignatureSendFailureCode.invalidClientEmail,
        ),
        ContractViewer.driver,
      )!;

      expect(clientView, driverView);
      expect(clientView.blockedCase, ContractBlockedCase.otherPartyPending);
      expect(clientView.title, 'Envio para assinatura pausado');
      expect(
        clientView.subtitle,
        'Estamos aguardando um ajuste cadastral da outra parte para liberar o '
        'contrato.',
      );
      expect(
        clientView.banner,
        const ContractBlockedBannerView(
          tone: ContractBlockedBannerTone.info,
          title: 'Aguarde a liberação da assinatura',
          message:
              'Assim que a pendência for resolvida, enviamos o contrato e '
              'avisamos você.',
        ),
      );
      expect(clientView.timelineTitle, 'Andamento');
      expect(clientView.lines, const [
        ContractTimelineLineView(
          label: 'Aceite da proposta',
          state: ContractTimelineStepState.done,
          detail: '05/12 às 14:20',
        ),
        ContractTimelineLineView(
          label: 'Ajuste cadastral da outra parte',
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
        ContractTimelineLineView(
          label: 'Assinatura do contrato',
          state: ContractTimelineStepState.upcoming,
        ),
      ]);
      expect(clientView.showsRefuse, isTrue);
      expect(clientView.actions, const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ]);
    });
  });

  group('sendFailedTechnical', () {
    test('uses party-specific signature order for client and driver', () {
      final contract = contractOf(signatureStatus: SignatureStatus.sendFailed);
      final clientView = viewOf(contract, ContractViewer.client)!;
      final driverView = viewOf(contract, ContractViewer.driver)!;

      expect(clientView.blockedCase, ContractBlockedCase.sendFailedTechnical);
      expect(clientView.title, 'Não foi possível enviar para assinatura');
      expect(
        clientView.banner,
        const ContractBlockedBannerView(
          tone: ContractBlockedBannerTone.info,
          title: 'A equipe Vanep já foi avisada',
          message:
              'Já estamos resolvendo. Avisamos quando liberar para assinatura.',
        ),
      );
      expect(clientView.lines.map((line) => line.label), [
        'Aceite da proposta',
        'Liberação da assinatura',
        'Sua assinatura',
        'Assinatura do motorista',
      ]);
      expect(driverView.lines.map((line) => line.label), [
        'Aceite da proposta',
        'Liberação da assinatura',
        'Assinatura do responsável',
        'Sua assinatura',
      ]);
      expect(clientView.showsRefuse, isTrue);
      expect(clientView.actions, const [
        ContractBlockedAction.refresh,
        ContractBlockedAction.talkToVanep,
      ]);
    });
  });

  group('documentFailed', () {
    test('handles failed and unknown document without refusal', () {
      for (final document in const [
        TestContractDocumentInfo.failed(),
        TestContractDocumentInfo(
          availability: ContractDocumentAvailability.unknown,
          pdfSha256: null,
        ),
      ]) {
        for (final viewer in ContractViewer.values) {
          final view = viewOf(contractOf(document: document), viewer)!;

          expect(view.blockedCase, ContractBlockedCase.documentFailed);
          expect(view.title, 'Não foi possível gerar o contrato');
          expect(
            view.banner,
            const ContractBlockedBannerView(
              tone: ContractBlockedBannerTone.attention,
              title: 'A equipe Vanep já está resolvendo',
              message:
                  'Avisamos você assim que o contrato estiver pronto para '
                  'assinar.',
            ),
          );
          expect(view.lines, const [
            ContractTimelineLineView(
              label: 'Aceite da proposta',
              state: ContractTimelineStepState.done,
              detail: '05/12 às 14:20',
            ),
            ContractTimelineLineView(
              label: 'Preparação do contrato',
              state: ContractTimelineStepState.failed,
              isEmphasized: true,
            ),
            ContractTimelineLineView(
              label: 'Assinatura do contrato',
              state: ContractTimelineStepState.upcoming,
            ),
          ]);
          expect(view.showsRefuse, isFalse);
          expect(view.actions, const [
            ContractBlockedAction.refresh,
            ContractBlockedAction.talkToVanep,
          ]);
        }
      }
    });
  });

  group('signingUnavailable', () {
    test('shows maintenance message with document generatedAt and no refusal', () {
      final contract = contractOf(signatureStatus: SignatureStatus.notSent);
      for (final viewer in ContractViewer.values) {
        final view = viewOf(
          contract,
          viewer,
          signingPhase: ContractSigningPhase.signingUnavailable,
        )!;

        expect(view.blockedCase, ContractBlockedCase.signingUnavailable);
        expect(view.title, 'Assinatura indisponível no momento');
        expect(
          view.subtitle,
          'Estamos passando por uma manutenção temporária. Tente novamente em '
          'breve.',
        );
        expect(view.banner, isNull);
        expect(view.lines, const [
          ContractTimelineLineView(
            label: 'Aceite da proposta',
            state: ContractTimelineStepState.done,
            detail: '05/12 às 14:20',
          ),
          ContractTimelineLineView(
            label: 'Contrato preparado',
            state: ContractTimelineStepState.done,
            detail: '05/12 às 14:35',
          ),
          ContractTimelineLineView(
            label: 'Aguardando liberação da assinatura',
            state: ContractTimelineStepState.current,
            isEmphasized: true,
          ),
        ]);
        expect(view.showsRefuse, isFalse);
        expect(view.actions, const [
          ContractBlockedAction.refresh,
          ContractBlockedAction.talkToVanep,
        ]);
      }
    });

    test('applies to awaitingClient and awaitingDriver when signing becomes disabled', () {
      final awaitingClientView = viewOf(
        contractOf(signatureStatus: SignatureStatus.awaitingClient),
        ContractViewer.client,
        signingPhase: ContractSigningPhase.signingUnavailable,
      )!;
      expect(
        awaitingClientView.blockedCase,
        ContractBlockedCase.signingUnavailable,
      );
      expect(awaitingClientView.lines[1].label, 'Contrato preparado');

      final awaitingDriverContract = contractOf(
        signatureStatus: SignatureStatus.awaitingDriver,
        clientSignedAt: clientSignedAt,
      );
      final driverView = viewOf(
        awaitingDriverContract,
        ContractViewer.driver,
        signingPhase: ContractSigningPhase.signingUnavailable,
      )!;
      expect(driverView.blockedCase, ContractBlockedCase.signingUnavailable);
      expect(driverView.lines, const [
        ContractTimelineLineView(
          label: 'Aceite da proposta',
          state: ContractTimelineStepState.done,
          detail: '05/12 às 14:20',
        ),
        ContractTimelineLineView(
          label: 'Assinatura do responsável',
          state: ContractTimelineStepState.done,
          detail: '05/12 às 15:10',
        ),
        ContractTimelineLineView(
          label: 'Aguardando liberação da assinatura',
          state: ContractTimelineStepState.current,
          isEmphasized: true,
        ),
      ]);

      final clientView = viewOf(
        awaitingDriverContract,
        ContractViewer.client,
        signingPhase: ContractSigningPhase.signingUnavailable,
      )!;
      expect(clientView.lines[1].label, 'Sua assinatura');
    });
  });
}
