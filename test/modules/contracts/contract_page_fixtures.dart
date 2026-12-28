import 'package:flutter/widgets.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_cancel_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_refusal_reason.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

import 'contracts_fixtures.dart';

final ptL10n = lookupAppLocalizations(const Locale('pt'));

final signingNow = DateTime(2026, 12, 3, 9, 30);

final signingDeadline = DateTime(2026, 12, 5, 15, 10);

final clientSignedAt = DateTime(2026, 12, 2, 14, 30);

final driverSignedAt = DateTime(2026, 12, 4, 9, 10);

// Mondays and Wednesdays from 01/02/2027, which is a Monday.
TestContract familyContract({
  ContractStatus status = ContractStatus.awaitingSignatures,
  TestContractSignature? signature,
  TestContractDocumentInfo? document = const TestContractDocumentInfo(),
  TestContractVehicle? vehicle,
  List<String> students = const ['Pedro Oliveira'],
  String? clientPhone,
  DateTime? closedAt,
}) {
  return TestContract(
    token: 'c1',
    status: status,
    clientName: 'Maria Oliveira',
    clientPhone: clientPhone,
    driverName: 'João Pedro Lima',
    vehicle: vehicle,
    startsOn: DateTime(2027, 2),
    endsOn: DateTime(2027, 12, 17),
    totalAmountCents: 360000,
    installmentAmountCents: 30000,
    lastInstallmentAmountCents: 30000,
    dueDay: 10,
    document: document,
    signature: signature,
    closedAt: closedAt,
    items: [
      for (final name in students)
        TestContractItem(
          dependentName: name,
          dependentAge: 8,
          schoolName: 'Colégio Delta',
          slots: testSlots(
            weekdays: const [Weekday.monday, Weekday.wednesday],
            outbound: const ClockTime(hour: 12, minute: 20),
            homebound: const ClockTime(hour: 18, minute: 10),
          ),
        ),
    ],
  );
}

const familyVan = TestContractVehicle(plate: 'QJK2D87', model: 'Master');

final signedSignature = TestContractSignature(
  status: SignatureStatus.signed,
  clientSignedAt: clientSignedAt,
  driverSignedAt: driverSignedAt,
  signedPdfSha256: 'sha-signed',
);

TestContractSignature awaitingClient({DateTime? deadlineAt}) =>
    TestContractSignature(deadlineAt: deadlineAt ?? signingDeadline);

TestContractSignature awaitingDriver({DateTime? deadlineAt}) =>
    TestContractSignature(
      status: SignatureStatus.awaitingDriver,
      clientSignedAt: clientSignedAt,
      deadlineAt: deadlineAt ?? signingDeadline,
    );

TestContractSignature sendFailed(SignatureSendFailureCode code) =>
    TestContractSignature(
      status: SignatureStatus.sendFailed,
      sendFailureCode: code,
    );

TestContractSignature cancelledFor(
  ContractCancelReason? reason, {
  ContractRefusalReason? refusal,
  DateTime? clientSigned,
  DateTime? driverSigned,
}) {
  return TestContractSignature(
    status: SignatureStatus.cancelled,
    cancelReason: reason,
    refusalReason: refusal,
    clientSignedAt: clientSigned,
    driverSignedAt: driverSigned,
  );
}

ContractPageInput pageInput(
  TestContract contract, {
  ContractViewer viewer = ContractViewer.client,
  ContractSummary? summary,
  bool hasSummary = true,
  DateTime? now,
  bool isDocumentSlow = false,
  ContractSigningPhase phase = ContractSigningPhase.none,
  bool hasTriedSigning = false,
  AppLocalizations? l10n,
}) {
  return ContractPageInput(
    l10n: l10n ?? ptL10n,
    contract: contract,
    summary: hasSummary
        ? summary ?? TestContractSummary(enrollmentFeeCents: 30000)
        : null,
    viewer: viewer,
    now: now ?? signingNow,
    isDocumentSlow: isDocumentSlow,
    signingPhase: phase,
    hasTriedSigning: hasTriedSigning,
  );
}

// "Você assina (current) até 05/12", to compare a whole timeline at once.
List<String> describeTimeline(List<VanepTimelineEntry> entries) => [
  for (final entry in entries)
    [
      '${entry.label} (${entry.state.name})',
      if (entry.isBusy) 'busy',
      ?entry.date,
    ].join(' '),
];

List<String> describeRows(List<ContractRowView> rows) => [
  for (final row in rows)
    switch (row) {
      ContractPartyRow(:final name, :final role, :final opensProfile) =>
        '$name, $role${opensProfile ? ', opens' : ''}',
      ContractStudentRow(:final student, :final caption) => [
        student.name,
        ?caption,
      ].join(', '),
      ContractScheduleRow(:final student) => 'schedule of ${student.name}',
      ContractVanRow(:final model, :final plate) => '$model $plate',
      ContractClausesRow() => 'clauses',
      ContractPdfRow(:final label, :final hint, :final isAvailable) => [
        label,
        ?hint,
        if (!isAvailable) 'unavailable',
      ].join(', '),
    },
];
