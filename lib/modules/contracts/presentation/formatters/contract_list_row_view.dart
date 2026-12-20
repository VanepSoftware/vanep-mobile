import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_phase.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

enum ContractListBadge { sign, waiting, upcoming, active, suspended }

class ContractListRowView extends Equatable {
  const ContractListRowView({
    required this.token,
    required this.title,
    required this.subtitle,
    required this.isClosed,
    required this.badge,
    this.badgeText,
  });

  final String token;

  final String title;

  final String? subtitle;

  final bool isClosed;

  final ContractListBadge? badge;

  // The text of a badge that carries a date: "Início 01/02".
  final String? badgeText;

  @override
  List<Object?> get props => [
    token,
    title,
    subtitle,
    isClosed,
    badge,
    badgeText,
  ];
}

ContractListRowView contractListRowViewOf(
  AppLocalizations l10n,
  ContractListItem item, {
  required ContractViewer viewer,
  required DateTime today,
}) {
  final badge = contractListBadgeOf(item, viewer, today: today);
  final dependents = joinFirstNames(l10n, item.dependentNames);
  final counterpart = switch (viewer) {
    ContractViewer.client => item.driverName,
    ContractViewer.driver => item.clientName,
  };
  final titleIsCounterpart =
      viewer == ContractViewer.driver || dependents.isEmpty;
  final title = titleIsCounterpart ? counterpart : dependents;
  final names = titleIsCounterpart ? dependents : counterpart;
  return ContractListRowView(
    token: item.token,
    title: title,
    subtitle: names.isEmpty ? null : names,
    isClosed: ContractListGroup.of(item.status) == ContractListGroup.closed,
    badge: badge,
    badgeText: badge == ContractListBadge.upcoming
        ? l10n.contractListStartsOn(formatDayAndMonth(l10n, item.startsOn))
        : null,
  );
}

bool isUpcomingContract(ContractListItem item, DateTime today) =>
    contractPhaseOf(
      status: item.status,
      startsOn: item.startsOn,
      today: today,
    ) ==
    ContractPhase.upcoming;

ContractListBadge? contractListBadgeOf(
  ContractListItem item,
  ContractViewer viewer, {
  required DateTime today,
}) {
  if (isUpcomingContract(item, today)) return ContractListBadge.upcoming;
  return switch (item.status) {
    ContractStatus.awaitingSignatures =>
      signatureTurnOfStatus(item.signatureStatus) == viewer
          ? ContractListBadge.sign
          : ContractListBadge.waiting,
    ContractStatus.suspended => ContractListBadge.suspended,
    ContractStatus.signed || ContractStatus.active =>
      viewer == ContractViewer.client ? ContractListBadge.active : null,
    _ => null,
  };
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
