import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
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

  test('each student gets a card with the school, shift and pickup', () {
    final student = viewOf().studentCards.single;

    expect(student.name, 'Pedro Oliveira');
    expect(student.subtitle, 'Colégio Delta · tarde');
    expect([for (final row in student.rows) row.label], ['Embarque']);
    expect(valuesOf(student.rows, 'Embarque'), ['QNL 5, Conj. F, casa 12']);
  });

  test('a student without a pickup address omits the pickup row', () {
    final student = viewOf(
      items: const [
        TestContractItem(
          dependentName: 'Pedro Oliveira',
          schoolName: 'Colégio Delta',
          pickupStreet: '',
          pickupNumber: null,
          pickupComplement: null,
          pickupNeighborhood: null,
          pickupCityName: '',
        ),
      ],
    ).studentCards.single;

    expect(student.rows, isEmpty);
  });

  test('every student shows the table, even with the same times each day', () {
    final view = viewOf();

    expect(view.studentCards.single.scheduleDays, [
      for (final day in ['Seg', 'Ter', 'Qua', 'Qui', 'Sex'])
        ContractScheduleDay(day: day, outbound: '12:05', homebound: '18:00'),
    ]);
  });

  test('a student riding in two shifts shows only the school', () {
    final view = viewOf(
      items: [
        TestContractItem(
          schoolName: 'Colégio Delta',
          slots: [
            TestScheduleSlot(weekday: Weekday.monday, leg: RouteLeg.outbound),
            TestScheduleSlot(
              weekday: Weekday.tuesday,
              leg: RouteLeg.outbound,
              shift: OperationShift.morning,
            ),
          ],
        ),
      ],
    );

    expect(view.studentCards.single.subtitle, 'Colégio Delta');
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

  test('a day missing a leg leaves a gap in the table', () {
    final view = viewOf(
      items: [
        TestContractItem(
          dependentName: 'Pedro Oliveira',
          schoolName: 'Colégio Delta',
          slots: [
            for (final day in weekdaysMondayToFriday)
              TestScheduleSlot(weekday: day, leg: RouteLeg.outbound),
            for (final day in weekdaysMondayToFriday)
              if (day != Weekday.wednesday)
                TestScheduleSlot(weekday: day, leg: RouteLeg.homebound),
          ],
        ),
      ],
    );

    final days = view.studentCards.single.scheduleDays;
    expect(days.map((day) => day.day), ['Seg', 'Ter', 'Qua', 'Qui', 'Sex']);
    expect(days[2], const ContractScheduleDay(day: 'Qua', outbound: '12:05'));
    expect(days.first.homebound, '12:05');
  });

  test('times that change by day get one row per day', () {
    final view = viewOf(
      items: [
        TestContractItem(
          slots: [
            TestScheduleSlot(weekday: Weekday.monday, leg: RouteLeg.outbound),
            TestScheduleSlot(
              weekday: Weekday.tuesday,
              leg: RouteLeg.outbound,
              pickupTime: const ClockTime(hour: 6, minute: 40),
            ),
          ],
        ),
      ],
    );

    expect(view.studentCards.single.scheduleDays, const [
      ContractScheduleDay(day: 'Seg', outbound: '12:05'),
      ContractScheduleDay(day: 'Ter', outbound: '06:40'),
    ]);
  });

  test('two students get a card each', () {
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
      [for (final student in view.studentCards) student.name],
      ['Pedro Oliveira', 'Ana Oliveira'],
    );
    expect(
      [for (final student in view.studentCards) student.scheduleDays.length],
      [5, 5],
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

    expect(active.statusLine, 'Ativo');
    expect(active.showsSignActions, isFalse);
    expect(unknown.statusLine, 'Situação não informada');
    expect(unknown.showsSignActions, isFalse);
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
        'Ativo',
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

    test('each student gets the same card as the guardian sees', () {
      final week = [
        for (final day in ['Seg', 'Ter', 'Qua', 'Qui', 'Sex'])
          ContractScheduleDay(day: day, outbound: '12:05', homebound: '18:00'),
      ];
      final cards = driverViewOf().studentCards;

      expect(
        [for (final card in cards) card.name],
        ['Theo Andrade', 'Alice Andrade'],
      );
      expect([for (final card in cards) card.scheduleDays], [week, week]);
    });

    test('a student whose days differ gets their own rows', () {
      final view = buildContractDetailView(
        l10n,
        now: testNow,
        contract: TestContract(
          clientName: 'Paula Andrade',
          items: [
            TestContractItem(
              dependentName: 'Alice Andrade',
              schoolName: 'Colégio Horizonte',
              slots: [
                TestScheduleSlot(
                  weekday: Weekday.monday,
                  leg: RouteLeg.outbound,
                ),
                TestScheduleSlot(
                  weekday: Weekday.tuesday,
                  leg: RouteLeg.homebound,
                ),
              ],
            ),
          ],
        ),
        summary: null,
        viewer: ContractViewer.driver,
      );

      expect(view.studentCards.single.scheduleDays, const [
        ContractScheduleDay(day: 'Seg', outbound: '12:05'),
        ContractScheduleDay(day: 'Ter', homebound: '12:05'),
      ]);
    });

    test('the card of each student carries the full pickup address', () {
      final student = driverViewOf().studentCards.first;

      expect([for (final row in student.rows) row.label], ['Embarque']);
      expect(valuesOf(student.rows, 'Embarque'), [
        'Rua das Flores, 123',
        'Jardins · São Paulo',
      ]);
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
}
