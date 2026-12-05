import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';

import '../contracts_fixtures.dart';

const pedro = TestContractItem(dependentName: 'Pedro Oliveira');

const ana = TestContractItem(
  dependentToken: 'dep-test-02',
  dependentName: 'Ana Oliveira',
);

// Local times, so the texts do not depend on the time zone of the machine.
final now = DateTime(2026, 12, 3, 16, 10);
final deadline = DateTime(2026, 12, 5, 15, 10);
final clientSignedAt = DateTime(2026, 12, 3, 15, 10);
final driverSignedAt = DateTime(2026, 12, 4, 8, 42);

const client = ContractViewer.client;
const driver = ContractViewer.driver;

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  TestContract contractOf(
    SignatureStatus? status, {
    SignatureSendFailureCode? sendFailureCode,
    DateTime? deadlineAt,
    DateTime? clientSigned,
    DateTime? driverSigned,
    String? signedPdfSha256,
    List<TestContractItem> items = const [pedro],
    ContractDocumentInfo? document = const TestContractDocumentInfo(),
    bool hasSignature = true,
    ContractStatus? contractStatus,
  }) {
    return TestContract(
      status:
          contractStatus ??
          switch (status) {
            SignatureStatus.signed => ContractStatus.signed,
            SignatureStatus.cancelled => ContractStatus.cancelled,
            _ => ContractStatus.awaitingSignatures,
          },
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      startsOn: DateTime(2027, 2),
      items: items,
      document: document,
      signature: hasSignature
          ? TestContractSignature(
              status: status,
              sendFailureCode: sendFailureCode,
              deadlineAt: deadlineAt,
              clientSignedAt: clientSigned,
              driverSignedAt: driverSigned,
              signedPdfSha256: signedPdfSha256,
            )
          : null,
    );
  }

  final notSent = contractOf(SignatureStatus.notSent);
  final sendFailedInvalidEmail = contractOf(
    SignatureStatus.sendFailed,
    sendFailureCode: SignatureSendFailureCode.invalidSignerEmail,
  );
  final sendFailedGeneric = contractOf(SignatureStatus.sendFailed);
  final sendFailedUnknown = contractOf(
    SignatureStatus.sendFailed,
    sendFailureCode: SignatureSendFailureCode.unknown,
  );
  final awaitingClient = contractOf(
    SignatureStatus.awaitingClient,
    deadlineAt: deadline,
  );
  final awaitingDriver = contractOf(
    SignatureStatus.awaitingDriver,
    deadlineAt: deadline,
    clientSigned: clientSignedAt,
  );
  final finishing = contractOf(
    SignatureStatus.finishing,
    clientSigned: clientSignedAt,
    driverSigned: driverSignedAt,
  );
  final signed = contractOf(
    SignatureStatus.signed,
    clientSigned: clientSignedAt,
    driverSigned: driverSignedAt,
    signedPdfSha256: 'abc',
  );

  ContractDetailView viewOf(
    Contract contract,
    ContractViewer viewer, {
    ContractSigningPhase phase = ContractSigningPhase.none,
    bool hasTriedSigning = false,
    DateTime? at,
  }) {
    return buildContractDetailView(
      l10n,
      contract: contract,
      summary: TestContractSummary(),
      viewer: viewer,
      now: at ?? now,
      signingPhase: phase,
      hasTriedSigning: hasTriedSigning,
    );
  }

  group('which view', () {
    for (final (name, contract, viewer, phase, expected) in [
      (
        'no signature',
        contractOf(null, hasSignature: false),
        client,
        ContractSigningPhase.none,
        ContractSignatureView.none,
      ),
      (
        'PDF pending',
        contractOf(
          SignatureStatus.notSent,
          document: const TestContractDocumentInfo.pending(),
        ),
        client,
        ContractSigningPhase.none,
        ContractSignatureView.none,
      ),
      (
        'unknown status',
        contractOf(null),
        client,
        ContractSigningPhase.none,
        ContractSignatureView.none,
      ),
      (
        'client preparing',
        notSent,
        client,
        ContractSigningPhase.preparing,
        ContractSignatureView.preparing,
      ),
      (
        'client preparing slow',
        notSent,
        client,
        ContractSigningPhase.preparingSlow,
        ContractSignatureView.preparingSlow,
      ),
      (
        'driver while preparing',
        notSent,
        driver,
        ContractSigningPhase.preparing,
        ContractSignatureView.waitingOther,
      ),
      (
        'client unavailable',
        notSent,
        client,
        ContractSigningPhase.signingUnavailable,
        ContractSignatureView.signingUnavailable,
      ),
      (
        'driver unavailable',
        notSent,
        driver,
        ContractSigningPhase.signingUnavailable,
        ContractSignatureView.signingUnavailable,
      ),
      (
        'client send failed',
        sendFailedInvalidEmail,
        client,
        ContractSigningPhase.none,
        ContractSignatureView.sendFailed,
      ),
      (
        'driver send failed',
        sendFailedGeneric,
        driver,
        ContractSigningPhase.none,
        ContractSignatureView.sendFailed,
      ),
      (
        'send failed overrides stale confirming',
        sendFailedGeneric,
        client,
        ContractSigningPhase.confirming,
        ContractSignatureView.sendFailed,
      ),
      (
        'client turn',
        awaitingClient,
        client,
        ContractSigningPhase.none,
        ContractSignatureView.yourTurn,
      ),
      (
        'driver before the turn',
        awaitingClient,
        driver,
        ContractSigningPhase.none,
        ContractSignatureView.waitingOther,
      ),
      (
        'client after signing',
        awaitingDriver,
        client,
        ContractSigningPhase.none,
        ContractSignatureView.waitingOther,
      ),
      (
        'driver turn',
        awaitingDriver,
        driver,
        ContractSigningPhase.none,
        ContractSignatureView.yourTurn,
      ),
      (
        'confirming',
        awaitingClient,
        client,
        ContractSigningPhase.confirming,
        ContractSignatureView.confirming,
      ),
      (
        'confirmation missing',
        awaitingClient,
        client,
        ContractSigningPhase.confirmMissing,
        ContractSignatureView.confirmMissing,
      ),
      (
        'finishing',
        finishing,
        driver,
        ContractSigningPhase.none,
        ContractSignatureView.finishing,
      ),
      (
        'finishing while confirming',
        finishing,
        driver,
        ContractSigningPhase.confirming,
        ContractSignatureView.finishing,
      ),
      (
        'signed',
        signed,
        client,
        ContractSigningPhase.none,
        ContractSignatureView.signed,
      ),
      (
        'cancelled',
        contractOf(SignatureStatus.cancelled),
        client,
        ContractSigningPhase.none,
        ContractSignatureView.cancelled,
      ),
    ]) {
      test(name, () {
        expect(viewOf(contract, viewer, phase: phase).signatureView, expected);
      });
    }

    test('a passed deadline is shown before the back cancels', () {
      for (final viewer in ContractViewer.values) {
        expect(
          viewOf(awaitingClient, viewer, at: deadline).signatureView,
          ContractSignatureView.deadlinePassed,
        );
      }
    });
  });

  group('client', () {
    test('your turn: deadline, hours left, review and refuse', () {
      final view = viewOf(awaitingClient, client);

      expect(
        view.signatureCard,
        const ContractSignatureCardView(
          tone: ContractSignatureCardTone.neutral,
          mark: ContractSignatureMark.draw,
          title: 'Aguardando sua assinatura',
          message: 'Assine até 05/12 às 15:10. Em seguida, o motorista assina.',
          hoursLeft: '47 h',
        ),
      );
      expect(view.signatureFooter.primary, ContractSignatureAction.review);
      expect(view.showsSignActions, isTrue);
      expect(view.showsRefusal, isTrue);
      expect(view.showsAmendmentNote, isTrue);
      expect(view.signatureLines, [
        const ContractSignatureLineView(
          avatarName: 'Maria Oliveira',
          title: 'Você',
          mark: ContractSignatureMark.hourglass,
          detail: 'Assina até 05/12 às 15:10',
        ),
        const ContractSignatureLineView(
          avatarName: 'João Pedro Lima',
          title: 'João Pedro Lima',
          mark: ContractSignatureMark.waiting,
          detail: 'Assina depois de você',
        ),
      ]);
    });

    test('under 12 hours the chip is urgent', () {
      final view = viewOf(
        awaitingClient,
        client,
        at: deadline.subtract(const Duration(hours: 3)),
      );

      expect(view.signatureCard!.hoursLeft, '3 h');
      expect(view.signatureCard!.isUrgent, isTrue);
    });

    test('preparing: no deadline, review and refuse', () {
      final view = viewOf(
        notSent,
        client,
        phase: ContractSigningPhase.preparing,
      );

      expect(view.signatureCard!.title, 'Aguardando sua assinatura');
      expect(view.signatureCard!.message, 'Em seguida, o motorista assina.');
      expect(view.signatureCard!.hoursLeft, isNull);
      expect(view.signatureFooter.primary, ContractSignatureAction.review);
      expect(view.showsRefusal, isTrue);
    });

    test('unavailable: review without refuse', () {
      final view = viewOf(
        notSent,
        client,
        phase: ContractSigningPhase.signingUnavailable,
      );

      expect(view.signatureFooter.primary, ContractSignatureAction.review);
      expect(view.showsRefusal, isFalse);
    });

    test('send failed with invalid email: guidance, no sign button, refusal on', () {
      final view = viewOf(sendFailedInvalidEmail, client);

      expect(
        view.signatureCard,
        const ContractSignatureCardView(
          tone: ContractSignatureCardTone.attention,
          mark: ContractSignatureMark.sendFailed,
          title: 'Não foi possível enviar para assinatura',
          message:
              'Um dos e-mails cadastrados não é aceito pelo serviço de '
              'assinatura digital (evite e-mails com "+"). Atualize o e-mail '
              'no perfil e fale com o suporte para reenviar o contrato.',
        ),
      );
      expect(view.signatureFooter, const ContractSignatureFooterView());
      expect(view.showsSignActions, isFalse);
      expect(view.showsRefusal, isTrue);
      expect(view.showsAmendmentNote, isFalse);
      expect(view.signatureLines, [
        const ContractSignatureLineView(
          avatarName: 'Maria Oliveira',
          title: 'Você',
          mark: ContractSignatureMark.waiting,
        ),
        const ContractSignatureLineView(
          avatarName: 'João Pedro Lima',
          title: 'João Pedro Lima',
          mark: ContractSignatureMark.waiting,
          detail: 'Assina depois de você',
        ),
      ]);
    });

    for (final (label, contract) in [
      ('null code', sendFailedGeneric),
      ('unknown code', sendFailedUnknown),
    ]) {
      test('send failed ($label): generic notice, no sign button, refusal on', () {
        final view = viewOf(contract, client);

        expect(
          view.signatureCard,
          const ContractSignatureCardView(
            tone: ContractSignatureCardTone.attention,
            mark: ContractSignatureMark.sendFailed,
            title: 'Não foi possível enviar para assinatura',
            message:
                'Não foi possível enviar o contrato para assinatura no momento. '
                'A equipe Vanep já foi avisada e vai resolver o envio.',
          ),
        );
        expect(view.signatureFooter, const ContractSignatureFooterView());
        expect(view.showsSignActions, isFalse);
        expect(view.showsRefusal, isTrue);
      });
    }

    test('confirming: reopen as secondary, the note and no refuse', () {
      final view = viewOf(
        awaitingClient,
        client,
        phase: ContractSigningPhase.confirming,
        hasTriedSigning: true,
      );

      expect(view.signatureCard!.title, 'Confirmando sua assinatura');
      expect(view.signatureCard!.mark, ContractSignatureMark.working);
      expect(view.signatureLines.first.detail, 'Confirmando a assinatura');
      expect(
        view.signatureFooter,
        const ContractSignatureFooterView(
          secondary: ContractSignatureAction.reopenSigning,
        ),
      );
      expect(
        view.signatureNote!.text,
        'Fechou a página antes de assinar? Abra de novo pelo botão abaixo. '
        'O link é o mesmo até o fim do prazo.',
      );
      expect(view.showsRefusal, isFalse);
      expect(view.showsSignActions, isFalse);
    });

    test('confirmation missing: hours in the line, reopen and refresh', () {
      final view = viewOf(
        awaitingClient,
        client,
        phase: ContractSigningPhase.confirmMissing,
        hasTriedSigning: true,
      );

      expect(view.signatureCard!.title, 'Ainda não recebemos sua assinatura');
      expect(view.signatureCard!.tone, ContractSignatureCardTone.attention);
      expect(view.signatureLines.first.detail, 'Assina até 05/12 às 15:10');
      expect(view.signatureLines.first.hoursLeft, '47 h');
      expect(
        view.signatureFooter,
        const ContractSignatureFooterView(
          primary: ContractSignatureAction.reopenSigning,
          secondary: ContractSignatureAction.refresh,
        ),
      );
      expect(view.showsRefusal, isFalse);
    });

    test('back on the contract after trying, the refusal stays hidden', () {
      expect(
        viewOf(awaitingClient, client, hasTriedSigning: true).showsRefusal,
        isFalse,
      );
    });

    test('waiting for the driver: first name in the sentence and the note', () {
      final view = viewOf(awaitingDriver, client);

      expect(view.signatureCard!.title, 'Aguardando o motorista');
      expect(
        view.signatureCard!.message,
        'João tem até 05/12 às 15:10 para assinar.',
      );
      expect(view.signatureCard!.hoursLeft, '47 h');
      expect(view.signatureLines, [
        ContractSignatureLineView(
          avatarName: 'Maria Oliveira',
          title: 'Você assinou',
          mark: ContractSignatureMark.signed,
          detail: '03/12 às 15:10',
        ),
        const ContractSignatureLineView(
          avatarName: 'João Pedro Lima',
          title: 'João Pedro Lima',
          mark: ContractSignatureMark.hourglass,
          detail: 'Assina até 05/12 às 15:10',
        ),
      ]);
      expect(
        view.signatureNote!.text,
        'Se o prazo passar sem a assinatura do motorista, o contrato é '
        'cancelado e você pode pedir um novo orçamento.',
      );
      expect(view.signatureFooter, const ContractSignatureFooterView());
      expect(view.showsRefusal, isFalse);
    });

    test('finishing: talk to the driver, the note and the original PDF', () {
      final view = viewOf(finishing, client);

      expect(view.signatureCard!.title, 'Assinaturas concluídas');
      expect(
        view.signatureFooter.secondary,
        ContractSignatureAction.talkToDriver,
      );
      expect(
        view.signatureNote!.text,
        'Você não precisa fazer nada. Avisamos por aqui e por e-mail quando '
        'o contrato estiver assinado.',
      );
      expect(view.pdfLabel, 'Contrato em PDF');
      expect(view.pdfHint, 'Ainda sem as assinaturas.');
      expect(view.signedPdfVersion, isNull);
      expect(view.signatureLines.last.title, 'João Pedro Lima assinou');
      expect(view.signatureLines.last.detail, '04/12 às 08:42');
    });

    test('signed: green card, the signed PDF and talk to the driver', () {
      final view = viewOf(signed, client);

      expect(
        view.signatureCard,
        const ContractSignatureCardView(
          tone: ContractSignatureCardTone.success,
          mark: ContractSignatureMark.taskDone,
          title: 'Contrato assinado',
          message: 'O transporte de Pedro começa em 1º de fevereiro de 2027.',
        ),
      );
      expect(view.pdfLabel, 'Contrato assinado (PDF)');
      expect(
        view.pdfHint,
        'Com as duas assinaturas e o registro de autenticidade',
      );
      expect(view.signedPdfVersion, 'abc');
      expect(
        view.signatureFooter.secondary,
        ContractSignatureAction.talkToDriver,
      );
      expect(view.showsAmendmentNote, isTrue);
    });

    test('in force: the status line again, with the signed PDF', () {
      for (final status in [
        ContractStatus.active,
        ContractStatus.suspended,
        ContractStatus.ended,
        ContractStatus.terminated,
      ]) {
        final view = viewOf(
          contractOf(
            SignatureStatus.signed,
            clientSigned: clientSignedAt,
            driverSigned: driverSignedAt,
            signedPdfSha256: 'abc',
            contractStatus: status,
          ),
          client,
        );

        expect(
          view.signatureView,
          ContractSignatureView.none,
          reason: '$status',
        );
        expect(view.signatureCard, isNull);
        expect(view.signatureLines, isEmpty);
        expect(view.signatureFooter, const ContractSignatureFooterView());
        expect(view.pdfLabel, 'Contrato assinado (PDF)');
        expect(view.signedPdfVersion, 'abc');
      }
    });

    test('signed without a signed file keeps the original PDF', () {
      final view = viewOf(
        contractOf(
          SignatureStatus.signed,
          clientSigned: clientSignedAt,
          driverSigned: driverSignedAt,
        ),
        client,
      );

      expect(view.pdfLabel, 'Contrato em PDF');
      expect(view.signedPdfVersion, isNull);
    });

    test('deadline passed: no actions and the turn line says so', () {
      final view = viewOf(awaitingClient, client, at: deadline);

      expect(view.signatureCard!.title, 'O prazo para assinar terminou.');
      expect(
        view.signatureCard!.message,
        'O contrato vai ser cancelado em instantes.',
      );
      expect(
        view.signatureLines.first.detail,
        'O prazo para assinar terminou.',
      );
      expect(view.signatureFooter, const ContractSignatureFooterView());
      expect(view.showsRefusal, isFalse);
      expect(view.showsSignActions, isFalse);
    });
  });

  group('driver', () {
    test('waiting for the client: refuse early with the note', () {
      final view = viewOf(awaitingClient, driver);

      expect(view.signatureCard!.title, 'Aguardando Maria');
      expect(
        view.signatureCard!.message,
        'Maria tem até 05/12 às 15:10 para assinar. Depois é a sua vez.',
      );
      expect(view.signatureCard!.hoursLeft, isNull);
      expect(view.showsRefusal, isTrue);
      expect(
        view.signatureNote!.text,
        'Não tem mais vaga? Recuse agora: Maria recebe o aviso e não assina '
        'à toa.',
      );
      expect(view.signatureLines, [
        const ContractSignatureLineView(
          avatarName: 'Maria Oliveira',
          title: 'Maria Oliveira',
          mark: ContractSignatureMark.hourglass,
          detail: 'Assina até 05/12 às 15:10',
        ),
        const ContractSignatureLineView(
          avatarName: 'João Pedro Lima',
          title: 'Você',
          mark: ContractSignatureMark.waiting,
          detail: 'Assina depois de Maria',
        ),
      ]);
      expect(view.signatureFooter, const ContractSignatureFooterView());
    });

    test('before the back sends: the client signs first', () {
      final view = viewOf(
        notSent,
        driver,
        phase: ContractSigningPhase.preparing,
      );

      expect(
        view.signatureCard!.message,
        'Maria assina primeiro. Depois é a sua vez.',
      );
      expect(view.showsRefusal, isTrue);
    });

    test('unavailable: the amber card and nothing to do', () {
      final view = viewOf(
        notSent,
        driver,
        phase: ContractSigningPhase.signingUnavailable,
      );

      expect(
        view.signatureCard,
        const ContractSignatureCardView(
          tone: ContractSignatureCardTone.attention,
          mark: ContractSignatureMark.pending,
          title: 'Assinatura pelo app indisponível',
          message:
              'A equipe Vanep vai combinar a assinatura deste contrato com as '
              'duas partes.',
        ),
      );
      expect(view.showsRefusal, isFalse);
      expect(view.signatureFooter, const ContractSignatureFooterView());
    });

    test('send failed: attention card, no sign button, refusal on', () {
      final view = viewOf(sendFailedInvalidEmail, driver);

      expect(view.signatureCard!.tone, ContractSignatureCardTone.attention);
      expect(view.signatureCard!.mark, ContractSignatureMark.sendFailed);
      expect(view.signatureCard!.title, 'Não foi possível enviar para assinatura');
      expect(view.signatureCard!.message, contains('evite e-mails com "+"'));
      expect(view.signatureFooter, const ContractSignatureFooterView());
      expect(view.showsSignActions, isFalse);
      expect(view.showsRefusal, isTrue);
      expect(view.signatureLines, [
        const ContractSignatureLineView(
          avatarName: 'Maria Oliveira',
          title: 'Maria Oliveira',
          mark: ContractSignatureMark.waiting,
        ),
        const ContractSignatureLineView(
          avatarName: 'João Pedro Lima',
          title: 'Você',
          mark: ContractSignatureMark.waiting,
          detail: 'Assina depois de Maria',
        ),
      ]);
    });

    test('your turn: the seat of the students and the hours left', () {
      final view = viewOf(awaitingDriver, driver);

      expect(view.signatureCard!.title, 'Sua vez de assinar');
      expect(
        view.signatureCard!.message,
        'Assine até 05/12 às 15:10 para confirmar a vaga de Pedro.',
      );
      expect(view.signatureCard!.hoursLeft, '47 h');
      expect(view.signatureFooter.primary, ContractSignatureAction.review);
      expect(view.showsRefusal, isTrue);
      expect(view.signatureLines.first.title, 'Maria Oliveira assinou');
    });

    test('finishing: students enter the route, in the plural', () {
      expect(
        viewOf(finishing, driver).signatureNote!.text,
        'Pedro entra na sua rota quando o contrato for finalizado. Avisamos '
        'por aqui e por e-mail.',
      );
      final twoStudents = contractOf(
        SignatureStatus.finishing,
        clientSigned: clientSignedAt,
        driverSigned: driverSignedAt,
        items: const [pedro, ana],
      );
      final view = viewOf(twoStudents, driver);
      expect(
        view.signatureNote!.text,
        'Pedro e Ana entram na sua rota quando o contrato for finalizado. '
        'Avisamos por aqui e por e-mail.',
      );
      expect(view.signatureFooter, const ContractSignatureFooterView());
    });

    test('signed: the date the students enter and see the van students', () {
      final view = viewOf(signed, driver);

      expect(
        view.signatureCard!.message,
        'Pedro entra na sua rota em 1º de fevereiro de 2027.',
      );
      expect(
        view.signatureFooter.secondary,
        ContractSignatureAction.seeVanStudents,
      );
      expect(view.signatureLines.last.title, 'Você assinou');
    });
  });

  test('without a signature the detail is as before', () {
    final view = viewOf(contractOf(null, hasSignature: false), client);

    expect(view.signatureCard, isNull);
    expect(view.signatureLines, isEmpty);
    expect(view.showsAmendmentNote, isTrue);
    expect(view.showsRefusal, isFalse);
  });
}
