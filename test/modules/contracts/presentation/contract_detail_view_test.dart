import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';

import '../../negotiations/negotiations_fixtures.dart';
import '../contracts_fixtures.dart';

const nbsp = '\u00a0';

const pedro = TestContractItem(
  dependentName: 'Pedro Oliveira',
  schoolName: 'Colégio Delta',
  pickupStreet: 'QNL 5, Conj. F',
  pickupNumber: 'casa 12',
  pickupComplement: null,
  pickupNeighborhood: 'Taguatinga',
  pickupCityName: 'Brasília',
);

final testNow = DateTime.utc(2026, 12, 4, 12);

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  ContractDetailView viewOf({
    List<TestContractItem> items = const [pedro],
    ContractStatus? status = ContractStatus.awaitingSignatures,
    ContractViewer viewer = ContractViewer.client,
    int? enrollmentFeeCents,
    ContractDocumentInfo? document = const TestContractDocumentInfo(),
    bool isDocumentSlow = false,
  }) {
    return buildContractDetailView(
      l10n,
      now: testNow,
      isDocumentSlow: isDocumentSlow,
      contract: TestContract(
        document: document,
        status: status,
        clientName: 'Maria Oliveira',
        driverName: 'João Pedro Lima',
        totalAmountCents: 360000,
        installments: 12,
        installmentAmountCents: 30000,
        dueDay: 10,
        startsOn: DateTime(2027, 2),
        endsOn: DateTime(2027, 12, 17),
        items: [
          for (final item in items)
            TestContractItem(
              dependentToken: item.dependentToken,
              dependentName: item.dependentName,
              schoolName: item.schoolName,
              pickupStreet: item.pickupStreet,
              pickupNumber: item.pickupNumber,
              pickupComplement: item.pickupComplement,
              pickupNeighborhood: item.pickupNeighborhood,
              pickupCityName: item.pickupCityName,
              slots: item.slots.isEmpty
                  ? roundTripSlotsOn(weekdaysMondayToFriday)
                  : item.slots,
            ),
        ],
      ),
      summary: TestContractSummary(enrollmentFeeCents: enrollmentFeeCents),
      viewer: viewer,
    );
  }

  List<String> valuesOf(List<ContractDetailRow> rows, String label) =>
      rows.firstWhere((row) => row.label == label).values;

  bool hasRow(List<ContractDetailRow> rows, String label) =>
      rows.any((row) => row.label == label);

  test('the summary has the total, the installments and the terms', () {
    final view = viewOf();

    expect(view.totalAmount, 'R\$${nbsp}3.600');
    expect(view.installmentsLine, 'R\$${nbsp}300/mês · 12x · todo dia 10');
    expect(valuesOf(view.summaryRows, 'Motorista'), ['João Pedro Lima']);
    expect(valuesOf(view.summaryRows, 'Van'), ['Master · QJK2D87']);
    expect(valuesOf(view.summaryRows, 'Período'), ['1 fev a 17 dez 2027']);
    expect(hasRow(view.summaryRows, 'Taxa de reserva'), isFalse);
    expect(hasRow(view.summaryRows, 'Aluno'), isFalse);
    expect(hasRow(view.summaryRows, 'Dias'), isFalse);
  });

  test('each student is a row that opens the detail with the driver', () {
    final student = viewOf().students.single;

    expect(student.name, 'Pedro Oliveira');
    expect(student.ageLabel, isNull);
    expect(student.detailTitle, 'Pedro');
    expect(student.detailCaption, 'Contrato com João Pedro Lima');
  });

  test('the detail has the school, the full pickup and the days', () {
    final detail = viewOf().students.single.detail;

    expect(detail.school, const VanepStudentPlace(title: 'Colégio Delta'));
    expect(
      detail.pickup,
      const VanepStudentPlace(
        title: 'QNL 5, Conj. F, casa 12',
        details: 'Taguatinga · Brasília',
      ),
    );
    expect(detail.ageLabel, isNull);
    expect(detail.days.map((day) => day.weekday), weekdaysMondayToFriday);
  });

  test('a pickup without the street is named by its area or omitted', () {
    TestContractItem withoutStreet({String? neighborhood, String city = ''}) =>
        TestContractItem(
          pickupStreet: '',
          pickupNumber: null,
          pickupComplement: null,
          pickupNeighborhood: neighborhood,
          pickupCityName: city,
        );

    expect(
      viewOf(
        items: [withoutStreet(neighborhood: 'Taguatinga', city: 'Brasília')],
      ).students.single.detail.pickup,
      const VanepStudentPlace(title: 'Taguatinga · Brasília'),
    );
    expect(
      viewOf(items: [withoutStreet()]).students.single.detail.pickup,
      isNull,
    );
  });

  test('two students get a row each', () {
    final view = viewOf(
      items: [
        pedro,
        const TestContractItem(
          dependentName: 'Ana Oliveira',
          schoolName: 'Colégio Delta',
        ),
      ],
    );

    expect(
      [for (final student in view.students) student.name],
      ['Pedro Oliveira', 'Ana Oliveira'],
    );
  });

  test('a reservation fee shows its row', () {
    expect(
      valuesOf(
        viewOf(enrollmentFeeCents: 30000).summaryRows,
        'Taxa de reserva',
      ),
      ['R\$${nbsp}300'],
    );
  });

  test('the parties are the guardian and the driver, without a CPF', () {
    expect(viewOf().parties, const [
      ContractParty(name: 'Maria Oliveira', role: 'Responsável'),
      ContractParty(name: 'João Pedro Lima', role: 'Motorista'),
    ]);
  });

  test('a fresh contract waits for the client signature, without hours', () {
    final view = viewOf();

    expect(view.statusLine, 'Aguardando sua assinatura');
    expect(view.statusHint, 'Em seguida, o motorista assina.');
    expect(view.showsSignatureIcon, isTrue);
    expect(view.showsSignActions, isTrue);
  });

  test('the driver waits for the client by the first name', () {
    final view = viewOf(viewer: ContractViewer.driver);

    expect(view.statusLine, 'Aguardando Maria assinar');
    expect(view.statusHint, isNull);
    expect(view.showsSignActions, isFalse);
  });

  test('other statuses read one label and have no actions', () {
    final active = viewOf(status: ContractStatus.active);
    final unknown = viewOf(status: null);

    expect(active.statusLine, 'Em vigor');
    expect(active.showsSignActions, isFalse);
    expect(unknown.statusLine, 'Situação não informada');
    expect(unknown.showsSignActions, isFalse);
  });

  group('the term of the contract', () {
    final startsOn = DateTime(2027, 2);
    final endsOn = DateTime(2027, 12, 17);

    ContractDetailView termView(
      ContractStatus status,
      DateTime now, {
      ContractViewer viewer = ContractViewer.client,
    }) {
      return buildContractDetailView(
        l10n,
        now: now,
        contract: TestContract(
          status: status,
          clientName: 'Maria Oliveira',
          driverName: 'João Pedro Lima',
          startsOn: startsOn,
          endsOn: endsOn,
          items: const [pedro],
        ),
        summary: TestContractSummary(),
        viewer: viewer,
      );
    }

    test('on the first day the client reads that the transport started', () {
      final client = termView(ContractStatus.active, startsOn);
      final driver = termView(
        ContractStatus.active,
        startsOn,
        viewer: ContractViewer.driver,
      );

      expect(client.statusLine, 'Em vigor');
      expect(client.statusHint, 'Transporte de Pedro iniciado hoje.');
      expect(client.termActions, [
        ContractTermAction.followTodayRoute,
        ContractTermAction.talkToDriver,
      ]);
      expect(client.showsAmendmentNote, isTrue);
      expect(driver.statusHint, isNull);
      expect(driver.termActions, [ContractTermAction.seeTodayRoute]);
    });

    test('a signed contract past its start reads as in force', () {
      final view = termView(ContractStatus.signed, DateTime(2027, 2, 3));

      expect(view.statusLine, 'Em vigor');
      expect(view.termActions, [
        ContractTermAction.followTodayRoute,
        ContractTermAction.talkToDriver,
      ]);
    });

    test('a day later the start line is gone', () {
      expect(
        termView(ContractStatus.active, DateTime(2027, 2, 10)).statusHint,
        isNull,
      );
    });

    test('a suspended contract has no route of today', () {
      expect(
        termView(ContractStatus.suspended, DateTime(2027, 3)).termActions,
        [ContractTermAction.talkToDriver],
      );
    });

    test('an ended contract tells where the students went', () {
      final client = termView(ContractStatus.ended, DateTime(2027, 12, 20));
      final driver = termView(
        ContractStatus.ended,
        DateTime(2027, 12, 20),
        viewer: ContractViewer.driver,
      );

      expect(client.statusLine, 'Contrato encerrado');
      expect(client.statusHint, 'Terminou em 17 de dezembro de 2027.');
      expect(
        client.endedNotice,
        'Pedro saiu da rota de João Pedro Lima. '
        'Horários disponíveis para um novo contrato.',
      );
      expect(client.termActions, [
        ContractTermAction.requestQuote,
        ContractTermAction.talkToDriver,
      ]);
      expect(client.showsAmendmentNote, isFalse);
      expect(
        driver.endedNotice,
        'Pedro saiu da rota e da lista de alunos da van.',
      );
      expect(driver.termActions, isEmpty);
    });
  });

  test('every status has its label', () {
    expect(
      [
        for (final status in ContractStatus.values)
          contractStatusLabel(l10n, status),
      ],
      [
        'Aguardando assinaturas',
        'Assinado',
        'Em vigor',
        'Suspenso',
        'Encerrado',
        'Rescindido',
        'Cancelado',
        'Substituído',
      ],
    );
  });

  test('without the summary there is no van, fee nor clauses', () {
    final view = buildContractDetailView(
      l10n,
      now: testNow,
      contract: TestContract(items: const [pedro]),
      summary: null,
      viewer: ContractViewer.client,
    );

    expect(
      [for (final row in view.summaryRows) row.label],
      ['Motorista', 'Período'],
    );
    expect(view.hasClauses, isFalse);
  });

  test('with the summary the clauses are there', () {
    expect(viewOf().hasClauses, isTrue);
  });

  group('the document of the contract', () {
    const pending = TestContractDocumentInfo.pending();
    const failed = TestContractDocumentInfo.failed();
    const unknown = TestContractDocumentInfo(
      availability: ContractDocumentAvailability.unknown,
      pdfSha256: null,
    );

    test('each state of the back has its view', () {
      expect(viewOf(document: null).documentView, ContractDocumentView.none);
      expect(
        viewOf(document: const TestContractDocumentInfo()).documentView,
        ContractDocumentView.ready,
      );
      expect(
        viewOf(document: pending).documentView,
        ContractDocumentView.generating,
      );
      expect(
        viewOf(document: pending, isDocumentSlow: true).documentView,
        ContractDocumentView.slow,
      );
      expect(
        viewOf(document: failed).documentView,
        ContractDocumentView.unavailable,
      );
      expect(
        viewOf(document: unknown).documentView,
        ContractDocumentView.unavailable,
      );
    });

    test('a ready document keeps the status, the PDF and the actions', () {
      final view = viewOf(document: const TestContractDocumentInfo());

      expect(view.showsStatusLine, isTrue);
      expect(view.showsSignActions, isTrue);
      expect(view.opensPdf, isTrue);
      expect(view.pdfStateHint, isNull);
      expect(view.documentNotice, isNull);
      expect(view.documentFooter, isNull);
    });

    test('while generating, only the notice is on top and nobody signs', () {
      final view = viewOf(document: pending);

      expect(view.showsStatusLine, isFalse);
      expect(view.showsSignActions, isFalse);
      expect(view.opensPdf, isFalse);
      expect(view.pdfStateHint, 'Gerando…');
      expect(view.hasClauses, isTrue);
      expect(
        view.documentNotice,
        const ContractDocumentNoticeView(
          title: 'Gerando o documento do contrato',
          message:
              'Leva só alguns segundos. Enquanto isso, você já pode ler as '
              'cláusulas em destaque.',
        ),
      );
      expect(
        view.documentFooter,
        const ContractDocumentFooterView(
          label: 'Gerando documento…',
          isWorking: true,
        ),
      );
    });

    test('a slow document offers to refresh', () {
      final view = viewOf(document: pending, isDocumentSlow: true);

      expect(view.showsStatusLine, isFalse);
      expect(
        view.documentNotice,
        const ContractDocumentNoticeView(
          title: 'Está demorando mais que o normal',
          message:
              'Pode continuar usando o app. Avisamos você quando o contrato '
              'estiver pronto para revisar.',
          offersRefresh: true,
        ),
      );
      expect(view.documentFooter?.label, 'Gerando documento…');
      expect(view.pdfStateHint, 'Gerando…');
    });

    test('a failed or unknown document is unavailable', () {
      for (final document in [failed, unknown]) {
        final view = viewOf(document: document);

        expect(view.showsStatusLine, isFalse);
        expect(view.showsSignActions, isFalse);
        expect(view.opensPdf, isFalse);
        expect(view.pdfStateHint, 'Indisponível no momento');
        expect(
          view.documentNotice,
          const ContractDocumentNoticeView(
            title: 'O documento ainda não está pronto',
            message:
                'Houve um problema com o PDF e a equipe Vanep já está '
                'resolvendo. O combinado não muda. Avisamos quando estiver '
                'pronto.',
          ),
        );
        expect(
          view.documentFooter,
          const ContractDocumentFooterView(label: 'Documento indisponível'),
        );
      }
    });

    test('the driver gets no client footer', () {
      expect(
        viewOf(document: pending, viewer: ContractViewer.driver).documentFooter,
        isNull,
      );
    });

    test('the driver waits for the PDF before the signature line', () {
      final view = viewOf(document: pending, viewer: ContractViewer.driver);

      expect(view.showsStatusLine, isFalse);
      expect(view.opensPdf, isFalse);
      expect(view.pdfStateHint, 'Gerando…');
      expect(view.hasClauses, isTrue);
      expect(
        view.documentNotice,
        const ContractDocumentNoticeView(
          title: 'Gerando o documento',
          message: 'O responsável assina primeiro, depois você.',
        ),
      );
    });

    test('a slow document offers the driver to refresh', () {
      final view = viewOf(
        document: pending,
        isDocumentSlow: true,
        viewer: ContractViewer.driver,
      );

      expect(
        view.documentNotice,
        const ContractDocumentNoticeView(
          title: 'Gerando o documento',
          message: 'O responsável assina primeiro, depois você.',
          offersRefresh: true,
        ),
      );
    });

    test('a failed document is with the Vanep team for the driver', () {
      final view = viewOf(document: failed, viewer: ContractViewer.driver);

      expect(view.showsStatusLine, isFalse);
      expect(view.pdfStateHint, 'Indisponível no momento');
      expect(
        view.documentNotice,
        const ContractDocumentNoticeView(
          title: 'O documento ainda não está pronto',
          message:
              'O documento está com a equipe Vanep. Nada muda no que foi '
              'combinado.',
        ),
      );
    });

    test('a ready document gives the driver the line back', () {
      final view = viewOf(
        document: const TestContractDocumentInfo(),
        viewer: ContractViewer.driver,
      );

      expect(view.showsStatusLine, isTrue);
      expect(view.statusLine, 'Aguardando Maria assinar');
      expect(view.documentNotice, isNull);
      expect(view.opensPdf, isTrue);
    });
  });

  test('a contract without its document has no PDF and no signing', () {
    final view = buildContractDetailView(
      l10n,
      now: testNow,
      contract: TestContract(
        status: ContractStatus.awaitingSignatures,
        items: const [pedro],
        document: null,
      ),
      summary: null,
      viewer: ContractViewer.client,
    );

    expect(view.hasDocument, isFalse);
    expect(view.showsSignActions, isFalse);
  });

  group('the driver side', () {
    ContractDetailView driverViewOf({
      ContractStatus status = ContractStatus.awaitingSignatures,
    }) {
      return buildContractDetailView(
        l10n,
        now: testNow,
        contract: TestContract(
          status: status,
          clientName: 'Paula Andrade',
          driverName: 'Carlos Souza',
          items: [
            TestContractItem(
              dependentName: 'Theo Andrade',
              schoolName: 'Colégio Horizonte',
              slots: roundTripSlotsOn(weekdaysMondayToFriday),
            ),
            TestContractItem(
              dependentName: 'Alice Andrade',
              schoolName: 'Colégio Horizonte',
              slots: roundTripSlotsOn(weekdaysMondayToFriday),
            ),
          ],
        ),
        summary: TestContractSummary(enrollmentFeeCents: 62000),
        viewer: ContractViewer.driver,
      );
    }

    test('waits for the guardian by her first name', () {
      final view = driverViewOf();

      expect(view.statusLine, 'Aguardando Paula assinar');
      expect(view.showsWaitingIcon, isTrue);
      expect(view.showsSignActions, isFalse);
    });

    test('the summary has the van, the period and the fee only', () {
      expect(
        [for (final row in driverViewOf().summaryRows) row.label],
        ['Van', 'Período', 'Taxa de reserva'],
      );
    });

    test('each student row shows the age to the driver', () {
      final view = buildContractDetailView(
        l10n,
        now: testNow,
        contract: TestContract(
          clientName: 'Paula Andrade',
          items: const [
            TestContractItem(dependentName: 'Theo Andrade', dependentAge: 7),
            TestContractItem(dependentName: 'Alice Andrade', dependentAge: 10),
          ],
        ),
        summary: null,
        viewer: ContractViewer.driver,
      );

      expect(
        [for (final student in view.students) student.ageLabel],
        ['7 anos', '10 anos'],
      );
      expect(view.students.first.detail.ageLabel, '7 anos');
      expect(view.students.first.detailCaption, 'Contrato com Paula Andrade');
    });

    test('the detail shows the pickup window with the wait', () {
      final detail = buildContractDetailView(
        l10n,
        now: testNow,
        contract: TestContract(
          driverWaitToleranceMinutes: 10,
          items: [
            TestContractItem(
              pickupStateUf: 'SP',
              slots: roundTripSlotsOn(weekdaysMondayToFriday),
            ),
          ],
        ),
        summary: null,
        viewer: ContractViewer.driver,
      ).students.single.detail;

      expect(detail.pickup?.details, 'Jardins · São Paulo/SP');
      expect(detail.pickupRows, const [
        VanepStudentInfo(label: 'Espera no ponto', values: ['até 10 min']),
      ]);
      expect(
        detail.days.first.outboundTime,
        const ClockTime(hour: 12, minute: 5),
      );
    });

    test('the driver is "you" among the parties', () {
      expect(driverViewOf().parties.last.role, 'Motorista · você');
    });

    test('the rows of the clauses and the PDF have no subtitle', () {
      final view = driverViewOf();

      expect(view.pdfLabel, 'Contrato completo em PDF');
      expect(view.pdfHint, isNull);
    });

    test('a contract without its summary keeps only the period', () {
      final view = buildContractDetailView(
        l10n,
        now: testNow,
        contract: TestContract(
          status: ContractStatus.awaitingSignatures,
          clientName: 'Paula Andrade',
          items: const [pedro],
          document: null,
        ),
        summary: null,
        viewer: ContractViewer.driver,
      );

      expect([for (final row in view.summaryRows) row.label], ['Período']);
      expect(view.hasClauses, isFalse);
      expect(view.hasDocument, isFalse);
      expect(view.statusLine, 'Aguardando Paula assinar');
    });

    test('a signed contract has no waiting icon', () {
      expect(
        driverViewOf(status: ContractStatus.active).showsWaitingIcon,
        isFalse,
      );
    });
  });

  test('the client side keeps its layout', () {
    final view = viewOf();

    expect(view.pdfLabel, 'Contrato em PDF');
    expect(view.pdfHint, isNull);
    expect(view.showsWaitingIcon, isFalse);
  });

  test('the status card tone follows the contract status', () {
    expect(
      contractStatusToneOf(ContractStatus.active),
      ContractStatusTone.positive,
    );
    expect(
      contractStatusToneOf(ContractStatus.suspended),
      ContractStatusTone.attention,
    );
    expect(
      contractStatusToneOf(ContractStatus.cancelled),
      ContractStatusTone.negative,
    );
    expect(
      contractStatusToneOf(ContractStatus.ended),
      ContractStatusTone.neutral,
    );
  });
}
