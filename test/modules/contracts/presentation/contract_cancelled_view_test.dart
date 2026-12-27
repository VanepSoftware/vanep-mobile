import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_cancelled_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';

import '../contracts_fixtures.dart';

const pedro = TestContractItem(
  dependentName: 'Pedro Oliveira',
  schoolName: 'Colégio Delta',
);

const ana = TestContractItem(
  dependentToken: 'dep-test-02',
  dependentName: 'Ana Oliveira',
  schoolName: 'Colégio Delta',
);

// Local times, so the texts do not depend on the time zone of the machine.
final acceptedAt = DateTime(2026, 12, 1, 10, 12);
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

  Contract cancelled(
    ContractCancelReason? reason, {
    ContractRefusalReason? refusal,
    DateTime? clientAt,
    DateTime? driverAt,
    String? signedPdf,
    List<ContractItem> items = const [pedro],
  }) {
    return TestContract(
      token: 'c1',
      status: ContractStatus.cancelled,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      installmentAmountCents: 30000,
      startsOn: DateTime(2027, 2),
      endsOn: DateTime(2027, 12, 17),
      items: items,
      createdAt: acceptedAt,
      signature: TestContractSignature(
        status: SignatureStatus.cancelled,
        clientSignedAt: clientAt,
        driverSignedAt: driverAt,
        signedPdfSha256: signedPdf,
        cancelReason: reason,
        refusalReason: refusal,
      ),
    );
  }

  ContractCancelledView viewOf(Contract contract, ContractViewer viewer) {
    return contractCancelledViewOf(
      l10n,
      contract: contract,
      summary: TestContractSummary(),
      viewer: viewer,
    )!;
  }

  List<(String, ContractTimelineStepState, String?)> linesOf(
    ContractCancelledView view,
  ) => [for (final line in view.lines) (line.label, line.state, line.detail)];

  const notValid = 'Este contrato não vale para nenhuma das partes.';

  const done = ContractTimelineStepState.done;
  const failed = ContractTimelineStepState.failed;
  const notReached = ContractTimelineStepState.skipped;

  group('which contract is cancelled here', () {
    test('a contract without a signature keeps the VAN-31 detail', () {
      final contract = TestContract(status: ContractStatus.cancelled);

      expect(
        contractCancelledViewOf(
          l10n,
          contract: contract,
          summary: null,
          viewer: client,
        ),
        isNull,
      );
    });

    test('a signature still open is not cancelled', () {
      final contract = TestContract(
        status: ContractStatus.awaitingSignatures,
        signature: const TestContractSignature(),
      );

      expect(isCancelledSignature(contract), isFalse);
    });
  });

  group('the other party refused', () {
    test('the client reads the driver and the reason they picked', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.driverRefused,
          refusal: ContractRefusalReason.noSeats,
          clientAt: clientSignedAt,
        ),
        client,
      );

      expect(view.cancelledCase, ContractCancelledCase.otherRefused);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.person,
          personName: 'João Pedro Lima',
          title: 'João recusou o contrato',
          caption: 'Seu motorista',
          reason: 'Não tenho mais vaga',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Sua assinatura', done, '03/12 às 15:10'),
        ('João recusou', failed, null),
      ]);
      expect(
        view.nextStep,
        'Pedro está livre para outro motorista. Busque de novo e peça um '
        'orçamento.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.search);
      expect(view.actions, [
        ContractCancelledAction.searchDriver,
        ContractCancelledAction.talkToVanep,
      ]);
    });

    test('the driver reads the client and the reason they picked', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.clientRefused,
          refusal: ContractRefusalReason.foundAnotherTransport,
        ),
        driver,
      );

      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.person,
          personName: 'Maria Oliveira',
          title: 'Maria recusou o contrato',
          reason: 'Encontrei outro transporte',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Maria recusou', failed, null),
        ('Sua assinatura', notReached, null),
      ]);
      expect(view.nextStep, 'A vaga de Pedro na sua van continua livre.');
      expect(view.nextStepMark, ContractCancelledNextMark.seat);
      expect(view.actions, [
        ContractCancelledAction.seeNegotiations,
        ContractCancelledAction.talkToVanep,
      ]);
    });

    test('"Outro" is read without a reason', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.clientRefused,
          refusal: ContractRefusalReason.other,
        ),
        driver,
      );

      expect(view.reason.title, 'Maria recusou o contrato');
      expect(view.reason.reason, isNull);
      expect(view.lines[1].label, 'Maria recusou');
    });

    test('two students agree with the sentence', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.driverRefused,
          refusal: ContractRefusalReason.cannotServeRoute,
          items: const [pedro, ana],
        ),
        client,
      );

      expect(
        view.nextStep,
        'Pedro e Ana estão livres para outro motorista. Busque de novo e '
        'peça um orçamento.',
      );
    });
  });

  group('you refused', () {
    test('the client, in the first person', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.clientRefused,
          refusal: ContractRefusalReason.foundAnotherTransport,
        ),
        client,
      );

      expect(view.cancelledCase, ContractCancelledCase.youRefused);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.person,
          personName: 'Maria Oliveira',
          title: 'Você recusou o contrato',
          reason: 'Encontrei outro transporte',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Você recusou', failed, null),
        ('Assinatura do motorista', notReached, null),
      ]);
      expect(
        view.nextStep,
        'Trans Vans recebeu o aviso. Se mudar de ideia, peça um novo orçamento: '
        'ele monta uma nova proposta.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.info);
      expect(view.actions, [
        ContractCancelledAction.searchDriver,
        ContractCancelledAction.requestQuote,
      ]);
    });

    test('the driver, after the client signed', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.driverRefused,
          refusal: ContractRefusalReason.noSeats,
          clientAt: clientSignedAt,
        ),
        driver,
      );

      expect(view.reason.mark, ContractCancelledReasonMark.person);
      expect(view.reason.personName, 'João Pedro Lima');
      expect(view.reason.title, 'Você recusou o contrato');
      expect(view.reason.reason, 'Não tenho mais vaga');
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Assinatura do responsável', done, '03/12 às 15:10'),
        ('Você recusou', failed, null),
      ]);
      expect(
        view.nextStep,
        'Maria recebeu o aviso com o motivo e pode procurar outro motorista.',
      );
      expect(view.actions, [
        ContractCancelledAction.seeNegotiations,
        ContractCancelledAction.talkToVanep,
      ]);
    });

    test('"Outro" has no reason', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.clientRefused,
          refusal: ContractRefusalReason.other,
        ),
        client,
      );

      expect(view.reason.title, 'Você recusou o contrato');
      expect(view.reason.reason, isNull);
      expect(view.lines[1].label, 'Você recusou');
    });

    test(
      'the driver with "Outro" does not claim the client sees the reason',
      () {
        final view = viewOf(
          cancelled(
            ContractCancelReason.driverRefused,
            refusal: ContractRefusalReason.other,
          ),
          driver,
        );

        expect(view.reason.reason, isNull);
        expect(
          view.nextStep,
          'Maria recebeu o aviso e pode procurar outro motorista.',
        );
      },
    );
  });

  group('a deadline passed', () {
    test('the client missed their own', () {
      final view = viewOf(
        cancelled(ContractCancelReason.signatureExpired),
        client,
      );

      expect(view.cancelledCase, ContractCancelledCase.yourDeadline);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.deadline,
          title: 'Você não assinou no prazo',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Você não assinou no prazo', failed, null),
        ('Assinatura do motorista', notReached, null),
      ]);
      expect(
        view.nextStep,
        'Ainda quer o transporte com Trans Vans? Peça um novo orçamento: ele monta '
        'uma nova proposta, e o contrato sai de novo depois do aceite.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.quote);
      expect(view.actions, [
        ContractCancelledAction.requestQuote,
        ContractCancelledAction.searchDrivers,
      ]);
    });

    test('the client reads that the driver missed theirs', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.signatureExpired,
          clientAt: clientSignedAt,
        ),
        client,
      );

      expect(view.cancelledCase, ContractCancelledCase.otherDeadline);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.deadline,
          title: 'João não assinou no prazo',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Sua assinatura', done, '03/12 às 15:10'),
        ('João não assinou no prazo', failed, null),
      ]);
      expect(
        view.nextStep,
        'Pedro está livre para outro motorista. Se ainda quiser Trans Vans, peça um '
        'novo orçamento.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.search);
      expect(view.actions, [
        ContractCancelledAction.searchDriver,
        ContractCancelledAction.requestQuote,
      ]);
    });

    test('the driver missed their own', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.signatureExpired,
          clientAt: clientSignedAt,
        ),
        driver,
      );

      expect(view.reason.title, 'Você não assinou no prazo');
      expect(view.lines.last.label, 'Você não assinou no prazo');
      expect(
        view.nextStep,
        'Maria também recebeu o aviso. Se ainda quiser o transporte, pede um novo '
        'orçamento e você manda uma nova proposta.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.info);
    });

    test('the driver reads that the client missed theirs', () {
      final view = viewOf(
        cancelled(ContractCancelReason.signatureExpired),
        driver,
      );

      expect(view.reason.title, 'Maria não assinou no prazo');
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Maria não assinou no prazo', failed, null),
        ('Sua assinatura', notReached, null),
      ]);
      expect(
        view.nextStep,
        'A vaga de Pedro na sua van continua livre. Se Maria ainda quiser o '
        'transporte, pede um novo orçamento.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.seat);
    });
  });

  group('the seat was taken', () {
    Contract slotTaken() => cancelled(
      ContractCancelReason.slotTaken,
      clientAt: clientSignedAt,
      driverAt: driverSignedAt,
    );

    test('the client sees the other contract in Vans', () {
      final view = viewOf(slotTaken(), client);

      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.seat,
          title: 'A vaga de Pedro já foi preenchida',
          reason:
              'Pedro já tem outro contrato assinado para os mesmos dias e '
              'trechos.',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Sua assinatura', done, '03/12 às 15:10'),
        ('Assinatura do motorista', done, '04/12 às 08:42'),
        ('Cancelado: vaga já preenchida', failed, null),
      ]);
      expect(view.lines.last.isEmphasized, isTrue);
      expect(
        view.nextStep,
        'O outro contrato de Pedro foi concluído antes deste e é o que vale. '
        'Ele aparece na aba Vans.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.vans);
      expect(view.actions, [
        ContractCancelledAction.seeVans,
        ContractCancelledAction.talkToVanep,
      ]);
    });

    test('the driver keeps the seat free', () {
      final view = viewOf(slotTaken(), driver);

      expect(view.lines[1].label, 'Assinatura do responsável');
      expect(view.lines[2].label, 'Sua assinatura');
      expect(
        view.nextStep,
        'Outro contrato de Pedro foi concluído antes deste. A vaga na sua van '
        'continua livre.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.seat);
    });
  });

  group('the Vanep team cancelled', () {
    test('before the driver signed, read by the client', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.adminCancelled,
          clientAt: clientSignedAt,
        ),
        client,
      );

      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.vanep,
          title: 'A equipe Vanep cancelou o contrato',
          validity: notValid,
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Sua assinatura', done, '03/12 às 15:10'),
        ('Assinatura do motorista', notReached, null),
        ('Cancelado pela equipe Vanep', failed, null),
      ]);
      expect(
        view.nextStep,
        'Tem dúvida sobre o cancelamento? A equipe Vanep explica o motivo e '
        'ajuda a encontrar outro motorista.',
      );
      expect(view.nextStepMark, ContractCancelledNextMark.support);
      expect(view.actions, [
        ContractCancelledAction.searchDriver,
        ContractCancelledAction.talkToVanep,
      ]);
    });

    test('before the driver signed, read by the driver', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.adminCancelled,
          clientAt: clientSignedAt,
        ),
        driver,
      );

      expect(view.reason.title, 'A equipe Vanep cancelou o contrato');
      expect(
        view.nextStep,
        'Tem dúvida sobre o cancelamento? A equipe Vanep explica o motivo. A '
        'vaga de Pedro na sua van continua livre.',
      );
    });

    test('after both signed: no longer valid', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.adminCancelled,
          clientAt: clientSignedAt,
          driverAt: driverSignedAt,
        ),
        client,
      );

      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.vanep,
          title: 'A equipe Vanep cancelou o contrato',
          validity: 'Este contrato não vale mais para nenhuma das partes.',
        ),
      );
      expect(linesOf(view), [
        ('Aceite da proposta', done, '01/12 às 10:12'),
        ('Sua assinatura', done, '03/12 às 15:10'),
        ('Assinatura do motorista', done, '04/12 às 08:42'),
        ('Cancelado pela equipe Vanep', failed, null),
      ]);
      expect(view.actions, [
        ContractCancelledAction.searchDriver,
        ContractCancelledAction.talkToVanep,
      ]);
    });
  });

  test('an unknown reason is a plain cancellation, with the team actions', () {
    final view = viewOf(cancelled(null, clientAt: clientSignedAt), client);

    expect(view.cancelledCase, ContractCancelledCase.unknown);
    expect(
      view.reason,
      const ContractCancelledReasonView(
        mark: ContractCancelledReasonMark.unknown,
        title: 'Este contrato foi cancelado',
        validity: notValid,
      ),
    );
    expect(linesOf(view), [
      ('Aceite da proposta', done, '01/12 às 10:12'),
      ('Sua assinatura', done, '03/12 às 15:10'),
      ('Assinatura do motorista', notReached, null),
    ]);
    expect(view.nextStepMark, ContractCancelledNextMark.support);
    expect(view.actions, [
      ContractCancelledAction.searchDriver,
      ContractCancelledAction.talkToVanep,
    ]);
  });

  test('only the case cancelled after signing says no longer valid', () {
    for (final contract in [
      cancelled(
        ContractCancelReason.slotTaken,
        clientAt: clientSignedAt,
        driverAt: driverSignedAt,
      ),
      cancelled(ContractCancelReason.driverRefused, clientAt: clientSignedAt),
      cancelled(ContractCancelReason.signatureExpired),
    ]) {
      final view = viewOf(contract, client);
      expect(view.reason.validity, notValid);
    }
  });

  group('either status marks the contract cancelled', () {
    test('a contract CANCELLED whose signature still says signed', () {
      final contract = TestContract(
        status: ContractStatus.cancelled,
        signature: const TestContractSignature(status: SignatureStatus.signed),
      );

      expect(isCancelledSignature(contract), isTrue);
    });

    test('a cancelled signature on a contract not yet read as cancelled', () {
      final contract = TestContract(
        status: ContractStatus.awaitingSignatures,
        signature: const TestContractSignature(
          status: SignatureStatus.cancelled,
        ),
      );

      expect(isCancelledSignature(contract), isTrue);
    });
  });

  test('a refusal without its reason is read without one', () {
    final view = viewOf(cancelled(ContractCancelReason.driverRefused), client);

    expect(view.reason.title, 'João recusou o contrato');
    expect(view.reason.reason, isNull);
    expect(view.lines[2].label, 'João recusou');
  });

  group('two students, as the driver reads them', () {
    const both = [pedro, ana];

    test('the seat after a refusal', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.clientRefused,
          refusal: ContractRefusalReason.noLongerNeeded,
          items: both,
        ),
        driver,
      );

      expect(
        view.nextStep,
        'As vagas de Pedro e Ana na sua van continuam livres.',
      );
    });

    test('the deadline of the client', () {
      final view = viewOf(
        cancelled(ContractCancelReason.signatureExpired, items: both),
        driver,
      );

      expect(
        view.nextStep,
        'As vagas de Pedro e Ana na sua van continuam livres. Se Maria ainda '
        'quiser o transporte, pede um novo orçamento.',
      );
    });

    test('the Vanep team', () {
      final view = viewOf(
        cancelled(ContractCancelReason.adminCancelled, items: both),
        driver,
      );

      expect(
        view.nextStep,
        'Tem dúvida sobre o cancelamento? A equipe Vanep explica o motivo. '
        'As vagas de Pedro e Ana na sua van continuam livres.',
      );
    });

    test('the seat taken, read by the client', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.slotTaken,
          clientAt: clientSignedAt,
          driverAt: driverSignedAt,
          items: both,
        ),
        client,
      );

      expect(view.reason.title, 'As vagas de Pedro e Ana já foram preenchidas');
      expect(
        view.reason.reason,
        'Pedro e Ana já têm outro contrato assinado para os mesmos dias e '
        'trechos.',
      );
    });

    test('the deadline of the driver, read by the client', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.signatureExpired,
          clientAt: clientSignedAt,
          items: both,
        ),
        client,
      );

      expect(
        view.nextStep,
        'Pedro e Ana estão livres para outro motorista. Se ainda quiser Trans Vans, '
        'peça um novo orçamento.',
      );
    });
  });

  test('every case has two actions at most, on both sides', () {
    for (final reason in [null, ...ContractCancelReason.values]) {
      for (final viewer in ContractViewer.values) {
        final view = viewOf(cancelled(reason), viewer);
        expect(view.actions.length, lessThanOrEqualTo(2));
      }
    }
  });

  group('in English', () {
    late AppLocalizations en;

    setUpAll(() async {
      await initializeDateFormatting('en');
      en = await AppLocalizations.delegate.load(const Locale('en'));
    });

    ContractCancelledView englishOf(Contract contract, ContractViewer viewer) {
      return contractCancelledViewOf(
        en,
        contract: contract,
        summary: TestContractSummary(),
        viewer: viewer,
      )!;
    }

    test('the client reads the refusal of the driver, with two students', () {
      final view = englishOf(
        cancelled(
          ContractCancelReason.driverRefused,
          refusal: ContractRefusalReason.noSeats,
          clientAt: clientSignedAt,
          items: const [pedro, ana],
        ),
        client,
      );

      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.person,
          personName: 'João Pedro Lima',
          title: 'João refused the contract',
          caption: 'Your driver',
          reason: 'I have no seats left',
          validity: "This contract isn't valid for either party.",
        ),
      );
      expect(view.lines.last.label, 'João refused');
      expect(
        view.nextStep,
        'Pedro and Ana are free for another driver. Search again and ask for '
        'a quote.',
      );
    });

    test('the seats of two students were taken', () {
      final view = englishOf(
        cancelled(
          ContractCancelReason.slotTaken,
          clientAt: clientSignedAt,
          driverAt: driverSignedAt,
          items: const [pedro, ana],
        ),
        driver,
      );

      expect(
        view.reason.title,
        'The seats for Pedro and Ana have already been taken',
      );
    });

    test('the driver reads the Vanep team, with one student', () {
      final view = englishOf(
        cancelled(
          ContractCancelReason.adminCancelled,
          clientAt: clientSignedAt,
        ),
        driver,
      );

      expect(view.reason.title, 'The Vanep team cancelled the contract');
      expect(view.lines.last.label, 'Cancelled by the Vanep team');
      expect(
        view.nextStep,
        'Questions about the cancellation? The Vanep team explains why. The '
        'seat for Pedro in your van is still free.',
      );
    });
  });

  group('the summary', () {
    test('the client sees the driver by full name and the van', () {
      final view = viewOf(
        cancelled(ContractCancelReason.signatureExpired),
        client,
      );

      expect(view.partyName, 'João Pedro Lima');
      expect(view.partyCaption, 'Master · QJK2D87');
      expect(view.summaryRows, const [
        ContractDetailRow(label: 'Valor', values: ['R\$ 300/mês · 12x']),
        ContractDetailRow(
          label: 'Aluno',
          values: ['Pedro Oliveira · Colégio Delta'],
        ),
        ContractDetailRow(label: 'Período', values: ['1 fev a 17 dez 2027']),
      ]);
    });

    test('the driver sees the client by full name', () {
      final view = viewOf(
        cancelled(
          ContractCancelReason.signatureExpired,
          items: const [pedro, ana],
        ),
        driver,
      );

      expect(view.partyName, 'Maria Oliveira');
      expect(view.partyCaption, 'Responsável');
      expect(view.summaryRows[1].label, 'Alunos');
      expect(view.summaryRows[1].values, hasLength(2));
    });
  });

  test('no line has the time of the cancellation', () {
    final view = viewOf(
      cancelled(ContractCancelReason.adminCancelled, clientAt: clientSignedAt),
      driver,
    );

    expect(view.lines.last.detail, isNull);
    expect(view.lines.where((line) => line.detail != null), hasLength(2));
  });

  group('contracted elsewhere (R8, M4)', () {
    test('client sees contracted elsewhere reason, step and Ver contratos', () {
      final view = viewOf(
        cancelled(ContractCancelReason.contractedElsewhere),
        client,
      );

      expect(view.cancelledCase, ContractCancelledCase.contractedElsewhere);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.otherContract,
          title: 'Contrato firmado com outro motorista',
          reason:
              'Pedro já tem contrato assinado para os mesmos dias e trechos.',
          validity: 'Este contrato não vale para nenhuma das partes.',
        ),
      );
      expect(
        view.lines.last,
        const ContractTimelineLineView(
          label: 'Cancelado: contrato firmado com outro motorista',
          state: ContractTimelineStepState.failed,
          isEmphasized: true,
        ),
      );
      expect(view.nextStep, isNull);
      expect(view.actions, const [ContractCancelledAction.seeContracts]);
    });

    test(
      'client pluralizes the contracted elsewhere reason for two students',
      () {
        final view = viewOf(
          cancelled(
            ContractCancelReason.contractedElsewhere,
            items: const [pedro, ana],
          ),
          client,
        );

        expect(
          view.reason.reason,
          'Pedro e Ana já têm contrato assinado para os mesmos dias e trechos.',
        );
      },
    );

    test('driver sees family hired another driver, free seat and actions', () {
      final view = viewOf(
        cancelled(ContractCancelReason.contractedElsewhere),
        driver,
      );

      expect(view.cancelledCase, ContractCancelledCase.contractedElsewhere);
      expect(
        view.reason,
        const ContractCancelledReasonView(
          mark: ContractCancelledReasonMark.otherContract,
          title: 'A família contratou outro motorista',
          reason: 'Maria Oliveira assinou com outro motorista.',
          validity: 'Este contrato não vale para nenhuma das partes.',
        ),
      );
      expect(
        view.lines.last,
        const ContractTimelineLineView(
          label: 'Cancelado: a família contratou outro motorista',
          state: ContractTimelineStepState.failed,
          isEmphasized: true,
        ),
      );
      expect(view.nextStep, 'A vaga na van continua livre.');
      expect(view.nextStepMark, ContractCancelledNextMark.seat);
      expect(view.actions, const [
        ContractCancelledAction.seeNegotiations,
        ContractCancelledAction.talkToVanep,
      ]);
    });
  });
}
