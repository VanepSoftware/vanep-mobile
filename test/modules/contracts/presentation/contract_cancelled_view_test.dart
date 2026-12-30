import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_builder.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

import '../contract_page_fixtures.dart';
import '../contracts_fixtures.dart';

void main() {
  setUpAll(() => initializeDateFormatting('pt'));

  const client = ContractViewer.client;
  const driver = ContractViewer.driver;

  ContractPageView viewOf(
    TestContractSignature? signature, {
    ContractViewer viewer = client,
    List<String> students = const ['Pedro Oliveira'],
  }) {
    return contractPageViewOf(
      pageInput(
        familyContract(
          status: ContractStatus.cancelled,
          signature: signature,
          students: students,
          closedAt: signingDeadline,
        ),
        viewer: viewer,
      ),
    );
  }

  final cases = [
    (
      'the driver refused, to the client',
      client,
      cancelledFor(
        ContractCancelReason.driverRefused,
        refusal: ContractRefusalReason.noSeats,
      ),
      'Motorista indisponível',
      'Não há mais vaga na van.',
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
    (
      'the driver refused for another reason',
      client,
      cancelledFor(
        ContractCancelReason.driverRefused,
        refusal: ContractRefusalReason.other,
      ),
      'Motorista indisponível',
      null,
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
    (
      'the client refused',
      client,
      cancelledFor(
        ContractCancelReason.clientRefused,
        refusal: ContractRefusalReason.foundAnotherTransport,
      ),
      'Você recusou o contrato',
      'Encontrei outro transporte.',
      [ContractAction.searchDriver, ContractAction.requestQuote],
    ),
    (
      'the client refused, to the driver',
      driver,
      cancelledFor(
        ContractCancelReason.clientRefused,
        refusal: ContractRefusalReason.noLongerNeeded,
      ),
      'O responsável recusou o contrato',
      'Não precisa mais do transporte.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'the driver refused, to the driver',
      driver,
      cancelledFor(
        ContractCancelReason.driverRefused,
        refusal: ContractRefusalReason.noSeats,
      ),
      'Você recusou o contrato',
      'Não tenho mais vaga.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'the client refused without a reason',
      client,
      cancelledFor(ContractCancelReason.clientRefused),
      'Você recusou o contrato',
      null,
      [ContractAction.searchDriver, ContractAction.requestQuote],
    ),
    (
      'the deadline of the driver, to the driver',
      driver,
      cancelledFor(
        ContractCancelReason.signatureExpired,
        clientSigned: clientSignedAt,
      ),
      'Você não assinou no prazo',
      'O prazo terminou em 05/12, às 15:10.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'the deadline of the client',
      client,
      cancelledFor(ContractCancelReason.signatureExpired),
      'Você não assinou no prazo',
      'O prazo terminou em 05/12, às 15:10.',
      [ContractAction.requestQuote, ContractAction.searchDriver],
    ),
    (
      'the deadline of the client, to the driver',
      driver,
      cancelledFor(ContractCancelReason.signatureExpired),
      'O responsável não assinou no prazo',
      'O prazo terminou em 05/12, às 15:10.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'the deadline of the driver',
      client,
      cancelledFor(
        ContractCancelReason.signatureExpired,
        clientSigned: clientSignedAt,
      ),
      'O motorista não assinou no prazo',
      'O prazo terminou em 05/12, às 15:10.',
      [ContractAction.searchDriver, ContractAction.requestQuote],
    ),
    (
      'the seat was taken',
      client,
      cancelledFor(ContractCancelReason.slotTaken),
      'A vaga já foi preenchida',
      'Pedro já tem contrato para os mesmos dias e trechos.',
      [ContractAction.seeVans, ContractAction.talkToSupport],
    ),
    (
      'the seat was taken, to the driver',
      driver,
      cancelledFor(ContractCancelReason.slotTaken),
      'A vaga já foi preenchida',
      'Pedro já tem contrato para os mesmos dias e trechos.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'contracted elsewhere',
      client,
      cancelledFor(ContractCancelReason.contractedElsewhere),
      'Outro contrato foi assinado',
      'Pedro já tem contrato para os mesmos dias e trechos.',
      [ContractAction.seeVans],
    ),
    (
      'contracted elsewhere, to the driver',
      driver,
      cancelledFor(ContractCancelReason.contractedElsewhere),
      'A família fechou com outro motorista',
      'Pedro já tem contrato para os mesmos dias e trechos.',
      [ContractAction.seeNegotiations, ContractAction.talkToSupport],
    ),
    (
      'by the team',
      client,
      cancelledFor(ContractCancelReason.adminCancelled),
      'Cancelado pela equipe Vanep',
      'Fale com o suporte para entender o motivo.',
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
    (
      'by the team after both signed',
      client,
      cancelledFor(
        ContractCancelReason.adminCancelled,
        clientSigned: clientSignedAt,
        driverSigned: driverSignedAt,
      ),
      'Cancelado pela equipe Vanep',
      'Os dois já tinham assinado. O transporte não vai acontecer.',
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
    (
      'without a reason',
      client,
      cancelledFor(null),
      'Este contrato foi cancelado',
      'O motivo não foi informado.',
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
    (
      'without a signature',
      client,
      null,
      'Este contrato foi cancelado',
      'O motivo não foi informado.',
      [ContractAction.searchDriver, ContractAction.talkToSupport],
    ),
  ];
  for (final (name, viewer, signature, title, text, actions) in cases) {
    test(name, () {
      final view = viewOf(signature, viewer: viewer);

      expect(view.hero?.title, 'Contrato cancelado');
      expect(view.closure?.title, title);
      expect(view.closure?.text, text);
      expect(view.actions, actions);
      expect(view.footer, isNull);
      expect(view.closing, isNull);
    });
  }

  for (final (reason, viewer, texts) in [
    (
      ContractCancelReason.driverRefused,
      client,
      {
        ContractRefusalReason.noSeats: 'Não há mais vaga na van.',
        ContractRefusalReason.cannotServeRoute:
            'O trajeto ou os horários não podem ser atendidos.',
        ContractRefusalReason.wrongContractData:
            'Há dados errados no contrato.',
        ContractRefusalReason.other: null,
      },
    ),
    (
      ContractCancelReason.clientRefused,
      driver,
      {
        ContractRefusalReason.foundAnotherTransport:
            'Encontrou outro transporte.',
        ContractRefusalReason.noLongerNeeded: 'Não precisa mais do transporte.',
        ContractRefusalReason.disagreeWithTerms:
            'Discorda de algum termo do contrato.',
        ContractRefusalReason.wrongContractData:
            'Há dados errados no contrato.',
        ContractRefusalReason.other: null,
      },
    ),
  ]) {
    test('what the ${viewer.name} reads of each reason of the other', () {
      expect({
        for (final refusal in texts.keys)
          refusal: viewOf(
            cancelledFor(reason, refusal: refusal),
            viewer: viewer,
          ).closure?.text,
      }, texts);
    });
  }

  test('in English, one and two students agree with the sentence', () async {
    await initializeDateFormatting('en');
    String? textOf(List<String> students) => contractPageViewOf(
      pageInput(
        familyContract(
          status: ContractStatus.cancelled,
          signature: cancelledFor(ContractCancelReason.slotTaken),
          students: students,
        ),
        l10n: lookupAppLocalizations(const Locale('en')),
      ),
    ).closure?.text;

    expect(
      textOf(['Pedro Oliveira']),
      'Pedro already has a contract for the same days and legs.',
    );
    expect(
      textOf(['Pedro Oliveira', 'Ana Oliveira']),
      'Pedro and Ana already have a contract for the same days and legs.',
    );
  });

  test('two students are both named', () {
    final view = viewOf(
      cancelledFor(ContractCancelReason.slotTaken),
      students: ['Pedro Oliveira', 'Lucas Oliveira'],
    );

    expect(
      view.closure?.text,
      'Pedro e Lucas já têm contrato para os mesmos dias e trechos.',
    );
    expect(view.facts[1].label, 'Alunos');
    expect(view.facts[1].value, 'Pedro Oliveira e Lucas Oliveira');
  });

  test('the facts of each party, and the seat of the driver', () {
    List<String> factsOf(List<VanepInfoItem> facts) => [
      for (final fact in facts) '${fact.label}: ${fact.value}',
    ];
    final refused = cancelledFor(ContractCancelReason.clientRefused);

    expect(factsOf(viewOf(refused).facts), [
      'Motorista: João Pedro Lima',
      'Aluno: Pedro Oliveira',
      'Valor: R\$\u00a0300/mês · 12x',
      'Período: 1º fev a 17 dez 2027',
    ]);
    expect(factsOf(viewOf(refused, viewer: driver).facts), [
      'Responsável: Maria Oliveira',
      'Aluno: Pedro Oliveira',
      'Valor: R\$\u00a0300/mês · 12x',
      'Período: 1º fev a 17 dez 2027',
      'Vaga na sua van: Livre',
    ]);
    expect(
      factsOf(
        viewOf(
          cancelledFor(ContractCancelReason.driverRefused),
          viewer: driver,
        ).facts,
      ),
      isNot(contains('Vaga na sua van: Livre')),
    );
  });

  test('a contract cancelled after both signed keeps the signed PDF', () {
    final view = viewOf(
      TestContractSignature(
        status: SignatureStatus.cancelled,
        cancelReason: ContractCancelReason.adminCancelled,
        clientSignedAt: clientSignedAt,
        driverSignedAt: driverSignedAt,
        signedPdfSha256: 'sha-signed',
      ),
    );

    expect(describeRows(view.rows), ['Contrato assinado em PDF']);
  });

  test('a cancelled signature already shows the contract as cancelled', () {
    final view = contractPageViewOf(
      pageInput(
        familyContract(
          signature: cancelledFor(ContractCancelReason.clientRefused),
        ),
      ),
    );

    expect(view.closure?.title, 'Você recusou o contrato');
  });
}
