import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_list_item.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';

enum ContractListBadge { sign, waiting, active, suspended }

class ContractListRowView extends Equatable {
  const ContractListRowView({
    required this.token,
    required this.title,
    required this.subtitle,
    required this.isClosed,
    required this.badge,
  });

  final String token;

  final String title;

  final String? subtitle;

  final bool isClosed;

  final ContractListBadge? badge;

  @override
  List<Object?> get props => [token, title, subtitle, isClosed, badge];
}

ContractListRowView contractListRowViewOf(
  AppLocalizations l10n,
  ContractListItem item, {
  required ContractViewer viewer,
  required DateTime now,
}) {
  final dependents = joinFirstNames(l10n, item.dependentNames);
  final counterpart = switch (viewer) {
    ContractViewer.client => item.driverName,
    ContractViewer.driver => item.clientName,
  };
  final titleIsCounterpart =
      viewer == ContractViewer.driver || dependents.isEmpty;
  final title = titleIsCounterpart ? counterpart : dependents;
  final names = titleIsCounterpart ? dependents : counterpart;
  final badge = contractListBadgeOf(item, viewer);
  final hoursLeft = badge == ContractListBadge.sign
      ? signatureHoursLeftOf(l10n, item, now)
      : null;
  return ContractListRowView(
    token: item.token,
    title: title,
    subtitle: contractListSubtitleOf(l10n, names, hoursLeft),
    isClosed: ContractListGroup.of(item.status) == ContractListGroup.closed,
    badge: badge,
  );
}

ContractListBadge? contractListBadgeOf(
  ContractListItem item,
  ContractViewer viewer,
) {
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

String? signatureHoursLeftOf(
  AppLocalizations l10n,
  ContractListItem item,
  DateTime now,
) {
  final deadline = item.signatureDeadlineAt;
  return deadline == null ? null : formatHoursLeft(l10n, now, deadline);
}

String? contractListSubtitleOf(
  AppLocalizations l10n,
  String names,
  String? hoursLeft,
) {
  if (hoursLeft == null) return names.isEmpty ? null : names;
  return names.isEmpty
      ? l10n.contractListDeadline(hoursLeft)
      : l10n.contractListSubtitleWithDeadline(names, hoursLeft);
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
