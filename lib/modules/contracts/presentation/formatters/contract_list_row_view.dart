import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';

class ContractListRowView extends Equatable {
  const ContractListRowView({
    required this.token,
    required this.title,
    required this.subtitle,
    this.label,
    this.tone = ContractTone.neutral,
    this.isMuted = false,
  });

  final String token;
  final String title;
  final String? subtitle;
  final String? label;
  final ContractTone tone;
  // The avatar loses its color, for what is over.
  final bool isMuted;

  @override
  List<Object?> get props => [token, title, subtitle, label, tone, isMuted];
}

// The students come first, and who the contract is with under them.
ContractListRowView contractListRowViewOf(
  AppLocalizations l10n,
  ContractListItem item, {
  required ContractViewer viewer,
  required DateTime now,
}) {
  final students = joinFirstNames(l10n, item.dependentNames);
  final counterpart = switch (viewer) {
    ContractViewer.client => item.driverName,
    ContractViewer.driver => item.clientName,
  };
  final (label, tone) = contractListLabelOf(
    l10n,
    item,
    viewer: viewer,
    now: now,
  );
  return ContractListRowView(
    token: item.token,
    title: students.isEmpty ? counterpart : students,
    subtitle: students.isEmpty ? null : counterpart,
    label: label,
    tone: tone,
    isMuted: label == null,
  );
}

(String?, ContractTone) contractListLabelOf(
  AppLocalizations l10n,
  ContractListItem item, {
  required ContractViewer viewer,
  required DateTime now,
}) {
  final isDriver = viewer == ContractViewer.driver;
  final phase = contractPhaseOf(
    status: item.status,
    startsOn: item.startsOn,
    today: now,
  );
  return switch (item.status) {
    ContractStatus.awaitingSignatures => pendingLabelOf(
      l10n,
      item,
      viewer: viewer,
      now: now,
    ),
    ContractStatus.suspended => (
      l10n.contractListSuspended,
      ContractTone.neutral,
    ),
    ContractStatus.signed ||
    ContractStatus.active when phase == ContractPhase.upcoming => (
      l10n.contractListStartsOn(formatDayAndMonth(l10n, item.startsOn)),
      ContractTone.neutral,
    ),
    ContractStatus.signed ||
    ContractStatus.active => (l10n.contractListActive, ContractTone.positive),
    ContractStatus.ended when isDriver => (
      l10n.contractStatusEnded,
      ContractTone.neutral,
    ),
    ContractStatus.terminated when isDriver => (
      l10n.contractStatusTerminated,
      ContractTone.neutral,
    ),
    ContractStatus.cancelled when isDriver => (
      l10n.contractStatusCancelled,
      ContractTone.neutral,
    ),
    _ => (null, ContractTone.neutral),
  };
}

// Only the driver, with many contracts at once, reads the hours left here.
(String, ContractTone) pendingLabelOf(
  AppLocalizations l10n,
  ContractListItem item, {
  required ContractViewer viewer,
  required DateTime now,
}) {
  final isViewerTurn = signatureTurnOfStatus(item.signatureStatus) == viewer;
  final deadline = item.signatureDeadlineAt;
  final hours = viewer == ContractViewer.client || deadline == null
      ? null
      : formatHoursLeft(l10n, now, deadline);
  if (isViewerTurn) {
    return (
      hours == null
          ? l10n.contractListSign
          : l10n.contractListSignWithHours(hours),
      ContractTone.attention,
    );
  }
  return (
    hours == null
        ? l10n.contractListWaiting
        : l10n.contractListWaitingWithHours(hours),
    ContractTone.neutral,
  );
}

String contractListGroupTitle(AppLocalizations l10n, ContractListGroup group) {
  return switch (group) {
    ContractListGroup.pending => l10n.contractListPendingTitle,
    ContractListGroup.active => l10n.contractListActiveTitle,
    ContractListGroup.closed => l10n.contractListClosedTitle,
  };
}

String contractListGroupEmpty(AppLocalizations l10n, ContractListGroup group) {
  return switch (group) {
    ContractListGroup.pending => l10n.contractListPendingEmpty,
    ContractListGroup.active => l10n.contractListActiveEmpty,
    ContractListGroup.closed => l10n.contractListClosedEmpty,
  };
}
