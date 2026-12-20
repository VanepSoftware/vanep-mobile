import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_outcome_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signature_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signed_view.dart';

import '../../negotiations/negotiations_fixtures.dart';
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

void main() {
  late AppLocalizations l10n;
  final today = DateTime(2026, 12, 20);

  setUpAll(() async {
    await initializeDateFormatting('pt');
    l10n = await AppLocalizations.delegate.load(const Locale('pt'));
  });

  TestContract signedContract({
    List<TestContractItem> items = const [pedro],
    String? signedPdfSha256 = 'sha-signed',
    bool bothSigned = true,
    SignatureStatus signatureStatus = SignatureStatus.signed,
  }) {
    return TestContract(
      status: ContractStatus.signed,
      clientName: 'Maria Oliveira',
      driverName: 'João Pedro Lima',
      startsOn: DateTime(2027, 2),
      endsOn: DateTime(2027, 12, 17),
      installments: 12,
      installmentAmountCents: 30000,
      createdAt: acceptedAt,
      items: items,
      signature: TestContractSignature(
        status: signatureStatus,
        clientSignedAt: bothSigned ? clientSignedAt : null,
        driverSignedAt: bothSigned ? driverSignedAt : null,
        signedPdfSha256: signedPdfSha256,
      ),
    );
  }

  ContractSignedView? viewOf(
    TestContract contract,
    ContractViewer viewer, {
    ContractSignatureView signatureView = ContractSignatureView.signed,
    TestContractSummary? summary,
  }) {
    return contractSignedViewOf(
      l10n,
      signatureView: signatureView,
      contract: contract,
      summary: summary ?? TestContractSummary(),
      viewer: viewer,
      today: today,
    );
  }

  test('the client sees the start, the driver and the van', () {
    final view = viewOf(signedContract(), ContractViewer.client)!;

    expect(view.startMonth, 'fev');
    expect(view.startDay, '1');
    expect(view.startDate, 'Segunda, 1º de fevereiro');
    expect(view.partyTitle, 'Seu motorista');
    expect(view.partyName, 'João Pedro Lima');
    expect(view.partyCaption, 'Master · QJK2D87');
    expect(view.primaryAction, ContractSignedAction.talkToDriver);
    expect(view.signedPdfVersion, 'sha-signed');
  });

  test('before the start, the client sees the days to go', () {
    final view = viewOf(signedContract(), ContractViewer.client)!;

    expect(view.startNote, 'Faltam 43 dias');
  });

  test('the driver sees the shift of the first day on the route', () {
    final morning = TestContractItem(
      dependentName: 'Pedro Oliveira',
      schoolName: 'Colégio Delta',
      slots: [
        for (final leg in RouteLeg.values)
          TestScheduleSlot(
            weekday: Weekday.monday,
            leg: leg,
            shift: OperationShift.morning,
          ),
        const TestScheduleSlot(
          weekday: Weekday.tuesday,
          leg: RouteLeg.outbound,
        ),
      ],
    );

    expect(
      viewOf(
        signedContract(items: [morning]),
        ContractViewer.driver,
      )!.startNote,
      'Pedro entra na rota da manhã nesse dia',
    );
  });

  test('two shifts on the first day leave the shift out', () {
    final mixed = TestContractItem(
      dependentName: 'Pedro Oliveira',
      schoolName: 'Colégio Delta',
      slots: const [
        TestScheduleSlot(
          weekday: Weekday.monday,
          leg: RouteLeg.outbound,
          shift: OperationShift.morning,
        ),
        TestScheduleSlot(weekday: Weekday.monday, leg: RouteLeg.homebound),
      ],
    );

    expect(
      viewOf(
        signedContract(items: [mixed, ana]),
        ContractViewer.driver,
      )!.startNote,
      'Pedro e Ana entram na rota nesse dia',
    );
  });

  test('a start on a day without legs leaves the driver note out', () {
    final weekdaysOnly = TestContractItem(
      dependentName: 'Pedro Oliveira',
      schoolName: 'Colégio Delta',
      slots: const [
        TestScheduleSlot(weekday: Weekday.tuesday, leg: RouteLeg.outbound),
      ],
    );

    expect(
      viewOf(
        signedContract(items: [weekdaysOnly]),
        ContractViewer.driver,
      )!.startNote,
      isNull,
    );
  });

  test('from the start on, the signed contract leaves its own page', () {
    expect(
      contractSignedViewOf(
        l10n,
        signatureView: ContractSignatureView.signed,
        contract: signedContract(),
        summary: null,
        viewer: ContractViewer.client,
        today: DateTime(2027, 2),
      ),
      isNull,
    );
  });

  test('the steps: the acceptance, then each party in signing order', () {
    expect(viewOf(signedContract(), ContractViewer.client)!.steps, const [
      ContractTimelineLineView(
        label: 'Aceite da proposta',
        state: ContractTimelineStepState.done,
        detail: '01/12 às 10:12',
      ),
      ContractTimelineLineView(
        label: 'Você assinou',
        state: ContractTimelineStepState.done,
        detail: '03/12 às 15:10',
      ),
      ContractTimelineLineView(
        label: 'João Pedro Lima assinou',
        state: ContractTimelineStepState.done,
        detail: '04/12 às 08:42',
      ),
    ]);
    expect(viewOf(signedContract(), ContractViewer.driver)!.steps, const [
      ContractTimelineLineView(
        label: 'Aceite da proposta',
        state: ContractTimelineStepState.done,
        detail: '01/12 às 10:12',
      ),
      ContractTimelineLineView(
        label: 'Maria Oliveira assinou',
        state: ContractTimelineStepState.done,
        detail: '03/12 às 15:10',
      ),
      ContractTimelineLineView(
        label: 'Você assinou',
        state: ContractTimelineStepState.done,
        detail: '04/12 às 08:42',
      ),
    ]);
  });

  test('the driver sees the client of the students and the van students', () {
    final view = viewOf(
      signedContract(items: const [pedro, ana]),
      ContractViewer.driver,
    )!;

    expect(view.partyTitle, 'Responsável');
    expect(view.partyName, 'Maria Oliveira');
    expect(view.partyCaption, 'Responsável por Pedro e Ana');
    expect(view.primaryAction, ContractSignedAction.seeVanStudents);
  });

  test('amount, students and period, as on the cancelled page', () {
    expect(viewOf(signedContract(), ContractViewer.client)!.overviewRows, [
      const ContractDetailRow(label: 'Valor', values: ['R\$ 300/mês · 12x']),
      const ContractDetailRow(
        label: 'Aluno',
        values: ['Pedro Oliveira · Colégio Delta'],
      ),
      const ContractDetailRow(
        label: 'Período',
        values: ['1 fev a 17 dez 2027'],
      ),
    ]);
  });

  test('without the summary, no van under the driver', () {
    final view = contractSignedViewOf(
      l10n,
      signatureView: ContractSignatureView.signed,
      contract: signedContract(),
      summary: null,
      viewer: ContractViewer.client,
      today: today,
    )!;

    expect(view.partyCaption, isNull);
  });

  test(
    'signed before the electronic signature: no signatures, original PDF',
    () {
      final contract = signedContract(
        signatureStatus: SignatureStatus.notSent,
        signedPdfSha256: null,
        bothSigned: false,
      );
      final signatureView = contractSignatureViewOf(
        contract: contract,
        viewer: ContractViewer.client,
        phase: ContractSigningPhase.none,
        now: DateTime(2026, 12, 5),
      );
      expect(signatureView, ContractSignatureView.signed);

      final view = viewOf(
        contract,
        ContractViewer.client,
        signatureView: signatureView,
      )!;

      expect(view.steps, const [
        ContractTimelineLineView(
          label: 'Aceite da proposta',
          state: ContractTimelineStepState.done,
          detail: '01/12 às 10:12',
        ),
      ]);
      expect(view.signedPdfVersion, isNull);
    },
  );

  test('only the signed state has this page', () {
    for (final signatureView in ContractSignatureView.values.where(
      (view) => view != ContractSignatureView.signed,
    )) {
      expect(
        viewOf(
          signedContract(),
          ContractViewer.client,
          signatureView: signatureView,
        ),
        isNull,
        reason: '$signatureView',
      );
    }
  });
}
