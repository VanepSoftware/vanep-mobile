import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_builder.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signing_view.dart';

import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt'));

  final yourTurn = familyContract(signature: awaitingClient());
  final finishing = familyContract(
    signature: TestContractSignature(
      status: SignatureStatus.finishing,
      clientSignedAt: clientSignedAt,
      driverSignedAt: driverSignedAt,
    ),
  );

  group('the document', () {
    final pending = familyContract(
      document: const TestContractDocumentInfo.pending(),
    );

    test('being generated: the step spins and nothing can be reviewed', () {
      final view = contractPageViewOf(pageInput(pending));

      expect(view.hero?.title, 'Preparando o contrato');
      expect(view.hero?.text, 'Leva alguns segundos.');
      expect(describeTimeline(view.timeline), [
        'Proposta aceita (done) 01/12',
        'Contrato quase pronto (current) busy',
        'Você assina (upcoming)',
        'Motorista assina (upcoming)',
      ]);
      expect(
        describeRows(view.rows).last,
        'Contrato em PDF, Gerando, unavailable',
      );
      expect(view.footer?.primary, ContractAction.review);
      expect(view.footer?.isPrimaryEnabled, isFalse);
      expect(view.closing, isNull);
    });

    test('taking longer: only refreshing is offered', () {
      final view = contractPageViewOf(pageInput(pending, isDocumentSlow: true));

      expect(
        view.hero?.text,
        'Está demorando mais que o normal. Avisamos quando ficar pronto.',
      );
      expect(view.footer?.primary, ContractAction.refresh);
    });

    test('with a problem before any signature: refresh or the support', () {
      final view = contractPageViewOf(
        pageInput(
          familyContract(document: const TestContractDocumentInfo.failed()),
        ),
      );

      expect(view.hero?.illustration, VanepIllustrationAsset.contractProblem);
      expect(view.hero?.title, 'O contrato ainda não está pronto');
      expect(
        describeRows(view.rows).last,
        'Contrato em PDF, Indisponível no momento, unavailable',
      );
      expect(view.footer?.primary, ContractAction.refresh);
      expect(view.footer?.secondary, ContractAction.talkToSupport);
    });

    test('the driver waits for the document without a review', () {
      ContractPageView driverViewOf(
        TestContractDocumentInfo document, {
        bool isSlow = false,
      }) => contractPageViewOf(
        pageInput(
          familyContract(document: document),
          viewer: ContractViewer.driver,
          isDocumentSlow: isSlow,
        ),
      );
      const pendingDocument = TestContractDocumentInfo.pending();

      final generating = driverViewOf(pendingDocument);
      expect(generating.hero?.title, 'Preparando o contrato');
      expect(describeTimeline(generating.timeline), [
        'Proposta aceita (done) 01/12',
        'Contrato quase pronto (current) busy',
        'Responsável assina (upcoming)',
        'Você assina (upcoming)',
      ]);
      expect(generating.footer, isNull);
      expect(
        driverViewOf(pendingDocument, isSlow: true).footer?.primary,
        ContractAction.refresh,
      );
      final failed = driverViewOf(const TestContractDocumentInfo.failed());
      expect(failed.hero?.title, 'O contrato ainda não está pronto');
      expect(failed.footer?.primary, ContractAction.refresh);
      expect(failed.footer?.secondary, ContractAction.talkToSupport);
    });

    test('a contract without a document has no PDF and no signing', () {
      final view = contractPageViewOf(
        pageInput(familyContract(document: null), hasSummary: false),
      );

      expect(describeRows(view.rows), [
        'João Pedro Lima, Motorista, opens',
        'Pedro Oliveira',
      ]);
      expect(view.footer?.primary, ContractAction.refresh);
      expect(view.closing, isNull);
    });

    test('ready before it is sent: the client goes first', () {
      final client = contractPageViewOf(pageInput(familyContract()));
      final driver = contractPageViewOf(
        pageInput(familyContract(), viewer: ContractViewer.driver),
      );

      expect(client.hero?.title, 'Sua vez de assinar');
      expect(client.hero?.text, 'Depois é a vez do motorista.');
      expect(client.footer?.primary, ContractAction.review);
      expect(driver.hero?.title, 'Esperando o responsável');
      expect(
        driver.hero?.text,
        'O contrato está pronto. Depois é a sua vez de assinar.',
      );
      expect(driver.footer, isNull);
    });

    test('a review needs the terms', () {
      final view = contractPageViewOf(
        pageInput(familyContract(), hasSummary: false),
      );

      expect(view.footer?.isPrimaryEnabled, isFalse);
      expect(describeRows(view.rows), isNot(contains('clauses')));
      expect(view.price?.enrollmentFee, isNull);
    });
  });

  group('the turn of the viewer', () {
    test('the client has the whole contract to check, and may refuse', () {
      final view = contractPageViewOf(pageInput(yourTurn));

      expect(view.hero?.deadline?.text, 'O prazo é sábado, 05/12, às 15:10.');
      expect(view.hero?.deadline?.isUrgent, isFalse);
      expect(describeTimeline(view.timeline), [
        'Proposta aceita (done) 01/12',
        'Você assina (current) até 05/12',
        'Motorista assina (upcoming)',
        'Primeira viagem (upcoming) 1º fev',
      ]);
      expect(view.price?.total, 'R\$\u00a03.600');
      expect(view.price?.installments, '12x de R\$\u00a0300');
      expect(view.price?.enrollmentFee, 'R\$\u00a0300');
      expect(view.price?.period, '1º fev a 17 dez 2027');
      expect(describeRows(view.rows), [
        'João Pedro Lima, Motorista, opens',
        'Pedro Oliveira',
        'clauses',
        'Contrato em PDF',
      ]);
      expect(view.showsChat, isTrue);
      expect(view.closing, ContractAction.refuse);
      expect(view.footer?.primary, ContractAction.review);
      expect(view.footer?.isPrimaryEnabled, isTrue);
    });

    for (final (deadline, text) in [
      (DateTime(2026, 12, 3, 14, 40), 'Faltam 5 horas, até as 14:40.'),
      (DateTime(2026, 12, 3, 10, 40), 'Falta 1 hora, até as 10:40.'),
      (DateTime(2026, 12, 3, 10), 'Falta menos de 1 hora, até as 10:00.'),
    ]) {
      test('under 12 hours it is urgent: $text', () {
        final view = contractPageViewOf(
          pageInput(
            familyContract(signature: awaitingClient(deadlineAt: deadline)),
          ),
        );

        expect(view.hero?.deadline?.text, text);
        expect(view.hero?.deadline?.isUrgent, isTrue);
      });
    }

    test('the driver sees the age of the student, the family and the van', () {
      final view = contractPageViewOf(
        pageInput(
          familyContract(signature: awaitingDriver(), vehicle: familyVan),
          viewer: ContractViewer.driver,
        ),
      );

      expect(view.hero?.title, 'Sua vez de assinar');
      expect(describeTimeline(view.timeline), [
        'Proposta aceita (done) 01/12',
        'Responsável assinou (done) 02/12',
        'Você assina (current) até 05/12',
        'Primeira viagem (upcoming) 1º fev',
      ]);
      expect(describeRows(view.rows), [
        'Maria Oliveira, Responsável',
        'Pedro Oliveira, 8 anos',
        'Master QJK2D87',
        'clauses',
        'Contrato em PDF',
      ]);
      expect(view.closing, ContractAction.refuse);
    });
  });

  group('waiting for the other party', () {
    test('the client already signed: no action is left', () {
      final view = contractPageViewOf(
        pageInput(familyContract(signature: awaitingDriver())),
      );

      expect(view.hero?.title, 'Esperando João assinar');
      expect(
        view.hero?.text,
        'Você já assinou. O prazo dele é sábado, 05/12, às 15:10.',
      );
      expect(describeRows(view.rows), ['Pedro Oliveira', 'Contrato em PDF']);
      expect(view.closing, isNull);
      expect(view.footer, isNull);
    });

    test('the driver may refuse early, with the note', () {
      final view = contractPageViewOf(
        pageInput(yourTurn, viewer: ContractViewer.driver),
      );

      expect(view.hero?.title, 'Esperando o responsável');
      expect(
        view.hero?.text,
        'O prazo é sábado, 05/12, às 15:10. Depois é a sua vez de assinar.',
      );
      expect(
        view.endNote?.text,
        'Sem vaga? Recuse antes que o responsável assine.',
      );
      expect(view.closing, ContractAction.refuse);
      expect(view.footer, isNull);
    });
  });

  group('after opening the signing page', () {
    test('confirming: the page can be opened again, and not refused', () {
      final view = contractPageViewOf(
        pageInput(
          yourTurn,
          phase: ContractSigningPhase.confirming,
          hasTriedSigning: true,
        ),
      );

      expect(view.hero?.title, 'Confirmando sua assinatura');
      expect(view.timelineNote?.text, contains('Fechou a página'));
      expect(describeTimeline(view.timeline)[1], 'Você assina (current) busy');
      expect(view.footer?.primary, isNull);
      expect(view.footer?.secondary, ContractAction.reopenSigning);
      expect(view.closing, isNull);
    });

    test('back on the contract after trying, the refusal stays hidden', () {
      final view = contractPageViewOf(
        pageInput(yourTurn, hasTriedSigning: true),
      );

      expect(view.hero?.title, 'Sua vez de assinar');
      expect(view.closing, isNull);
    });

    test('the driver confirms the own signature', () {
      final view = contractPageViewOf(
        pageInput(
          familyContract(signature: awaitingDriver()),
          viewer: ContractViewer.driver,
          phase: ContractSigningPhase.confirming,
          hasTriedSigning: true,
        ),
      );

      expect(describeTimeline(view.timeline), [
        'Proposta aceita (done) 01/12',
        'Responsável assinou (done) 02/12',
        'Você assina (current) busy',
        'Primeira viagem (upcoming) 1º fev',
      ]);
      expect(view.footer?.secondary, ContractAction.reopenSigning);
      expect(view.closing, isNull);
    });

    test('the signature did not arrive: open again, refresh or refuse', () {
      final view = contractPageViewOf(
        pageInput(
          yourTurn,
          phase: ContractSigningPhase.confirmMissing,
          hasTriedSigning: true,
        ),
      );

      expect(view.hero?.title, 'Sua assinatura não chegou');
      expect(view.hero?.deadline, isNotNull);
      expect(view.footer?.primary, ContractAction.reopenSigning);
      expect(view.footer?.secondary, ContractAction.refresh);
      expect(view.closing, ContractAction.refuse);
    });

    test('the signature did not arrive and the time is over: no deadline', () {
      final view = contractPageViewOf(
        pageInput(
          familyContract(
            signature: awaitingClient(deadlineAt: DateTime(2026, 12, 3, 9)),
          ),
          phase: ContractSigningPhase.confirmMissing,
          hasTriedSigning: true,
        ),
      );

      expect(view.hero?.title, 'Sua assinatura não chegou');
      expect(view.hero?.deadline, isNull);
      expect(describeTimeline(view.timeline)[1], 'Você assina (current)');
      expect(view.footer?.primary, ContractAction.reopenSigning);
      expect(view.closing, isNull);
    });
  });

  test('both signed: the PDF still has no signatures', () {
    final view = contractPageViewOf(pageInput(finishing));

    expect(view.hero?.title, 'Os dois assinaram');
    expect(view.hero?.text, 'O contrato fica pronto em cerca de um minuto.');
    expect(describeTimeline(view.timeline), [
      'Proposta aceita (done) 01/12',
      'Você assinou (done) 02/12',
      'Motorista assinou (done) 04/12',
      'Contrato quase pronto (current) busy',
      'Primeira viagem (upcoming) 1º fev',
    ]);
    expect(
      describeRows(view.rows).last,
      'Contrato em PDF, Ainda sem as assinaturas',
    );
    expect(view.footer, isNull);
  });

  test('both signed: the driver reads the family as the other party', () {
    final view = contractPageViewOf(
      pageInput(finishing, viewer: ContractViewer.driver),
    );

    expect(describeTimeline(view.timeline).sublist(1, 3), [
      'Responsável assinou (done) 02/12',
      'Você assinou (done) 04/12',
    ]);
    expect(view.showsChat, isTrue);
    expect(view.closing, isNull);
  });

  test('finishing for long says that it takes longer', () {
    final view = contractPageViewOf(
      pageInput(finishing, phase: ContractSigningPhase.finishingSlow),
    );

    expect(view.hero?.text, startsWith('Está demorando mais que o normal.'));
  });

  test('the deadline passed: who did not sign, with nothing to do', () {
    final contract = familyContract(
      signature: awaitingClient(deadlineAt: DateTime(2026, 12, 3, 9)),
    );
    final client = contractPageViewOf(pageInput(contract));
    final driver = contractPageViewOf(
      pageInput(contract, viewer: ContractViewer.driver),
    );

    expect(client.hero?.title, 'O prazo para assinar terminou');
    expect(describeTimeline(client.timeline), [
      'Proposta aceita (done) 01/12',
      'Você não assinou (failed) 03/12',
      'Motorista assina (upcoming)',
    ]);
    expect(
      describeTimeline(driver.timeline)[1],
      'Responsável não assinou (failed) 03/12',
    );
    expect(driver.closing, isNull);
    expect(client.closing, isNull);
    expect(client.footer, isNull);
  });

  test('preparing the signature holds the review of the client', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(
          signature: const TestContractSignature(
            status: SignatureStatus.notSent,
          ),
        ),
        phase: ContractSigningPhase.preparing,
      ),
    );

    expect(view.hero?.title, 'Preparando a assinatura');
    expect(view.footer?.isPrimaryEnabled, isFalse);
    expect(view.closing, ContractAction.refuse);
  });

  test('preparing for long offers to refresh', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(
          signature: const TestContractSignature(
            status: SignatureStatus.notSent,
          ),
        ),
        phase: ContractSigningPhase.preparingSlow,
      ),
    );

    expect(view.hero?.text, startsWith('Está demorando mais que o normal.'));
    expect(view.footer?.primary, ContractAction.refresh);
  });

  test('the hours left are only of the turn of the client', () {
    String? hoursOf(TestContract? contract) =>
        clientSignatureHoursLeftOf(ptL10n, contract, signingNow);

    expect(hoursOf(yourTurn), '53 h');
    expect(hoursOf(familyContract(signature: awaitingDriver())), isNull);
    expect(hoursOf(familyContract()), isNull);
    expect(
      hoursOf(familyContract(signature: const TestContractSignature())),
      isNull,
    );
    expect(
      hoursOf(
        familyContract(
          signature: awaitingClient(deadlineAt: DateTime(2026, 12, 3, 9)),
        ),
      ),
      isNull,
    );
    expect(hoursOf(null), isNull);
  });
}
