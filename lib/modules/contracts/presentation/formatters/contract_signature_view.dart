import 'package:equatable/equatable.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_signature.dart';
import 'package:vanep_mobile/modules/contracts/domain/signature_rules.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_document_availability.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_send_failure_code.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/signature_status.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';

// What the detail shows about the signature (D9).
enum ContractSignatureView {
  none,
  preparing,
  preparingSlow,
  signingUnavailable,
  sendFailed,
  yourTurn,
  waitingOther,
  confirming,
  confirmMissing,
  finishing,
  signed,
  deadlinePassed,
  cancelled,
}

enum ContractSignatureCardTone { neutral, info, attention, success }

enum ContractSignatureMark {
  draw,
  hourglass,
  working,
  pending,
  taskDone,
  signed,
  waiting,
  expired,
  sendFailed,
}

enum ContractSignatureAction {
  review,
  reopenSigning,
  refresh,
  talkToDriver,
  seeVanStudents,
}

enum ContractSignatureNoteMark { info, help, notifications, route }

class ContractSignatureCardView extends Equatable {
  const ContractSignatureCardView({
    required this.tone,
    required this.mark,
    required this.title,
    this.message,
    this.hoursLeft,
    this.isUrgent = false,
  });

  final ContractSignatureCardTone tone;

  final ContractSignatureMark mark;

  final String title;

  final String? message;

  final String? hoursLeft;

  final bool isUrgent;

  @override
  List<Object?> get props => [tone, mark, title, message, hoursLeft, isUrgent];
}

class ContractSignatureLineView extends Equatable {
  const ContractSignatureLineView({
    required this.avatarName,
    required this.title,
    required this.mark,
    this.detail,
    this.hoursLeft,
    this.isUrgent = false,
  });

  final String avatarName;

  final String title;

  final ContractSignatureMark mark;

  final String? detail;

  final String? hoursLeft;

  final bool isUrgent;

  @override
  List<Object?> get props => [
    avatarName,
    title,
    mark,
    detail,
    hoursLeft,
    isUrgent,
  ];
}

class ContractSignatureNoteView extends Equatable {
  const ContractSignatureNoteView({required this.text, required this.mark});

  final String text;

  final ContractSignatureNoteMark mark;

  @override
  List<Object?> get props => [text, mark];
}

// The bottom bar: the primary button and a secondary one under it.
class ContractSignatureFooterView extends Equatable {
  const ContractSignatureFooterView({this.primary, this.secondary});

  final ContractSignatureAction? primary;

  final ContractSignatureAction? secondary;

  @override
  List<Object?> get props => [primary, secondary];
}

ContractSignatureView contractSignatureViewOf({
  required Contract contract,
  required ContractViewer viewer,
  required ContractSigningPhase phase,
  required DateTime now,
}) {
  final signature = contract.signature;
  if (signature == null) return ContractSignatureView.none;
  if (signature.status == SignatureStatus.cancelled) {
    return ContractSignatureView.cancelled;
  }
  final isDocumentReady =
      contract.document?.availability == ContractDocumentAvailability.ready;
  if (!isDocumentReady) return ContractSignatureView.none;
  final isClient = viewer == ContractViewer.client;
  return switch (signature.status) {
    null || SignatureStatus.cancelled => ContractSignatureView.none,
    SignatureStatus.sendFailed => ContractSignatureView.sendFailed,
    SignatureStatus.finishing => ContractSignatureView.finishing,
    // Once the contract is in force, the VAN-31 status line takes over.
    SignatureStatus.signed when contract.status == ContractStatus.signed =>
      ContractSignatureView.signed,
    SignatureStatus.signed => ContractSignatureView.none,
    _ when phase == ContractSigningPhase.confirming =>
      ContractSignatureView.confirming,
    _ when phase == ContractSigningPhase.confirmMissing =>
      ContractSignatureView.confirmMissing,
    SignatureStatus.notSent => switch (phase) {
      ContractSigningPhase.signingUnavailable =>
        ContractSignatureView.signingUnavailable,
      _ when !isClient => ContractSignatureView.waitingOther,
      ContractSigningPhase.preparingSlow => ContractSignatureView.preparingSlow,
      _ => ContractSignatureView.preparing,
    },
    _ when hasTurnDeadlinePassed(signature, now) =>
      ContractSignatureView.deadlinePassed,
    _ when isViewerTurn(signature, viewer) => ContractSignatureView.yourTurn,
    _ => ContractSignatureView.waitingOther,
  };
}

String sendFailedMessageOf(
  AppLocalizations l10n,
  SignatureSendFailureCode? code,
) {
  return switch (code) {
    SignatureSendFailureCode.invalidSignerEmail =>
      l10n.contractSendFailedInvalidEmailMessage,
    SignatureSendFailureCode.unknown ||
    null => l10n.contractSendFailedGenericMessage,
  };
}

// "Pedro" or "Pedro e Ana": the first names of the students, in a sentence.
String contractStudentsOf(AppLocalizations l10n, Contract contract) {
  return joinFirstNames(l10n, [
    for (final item in contract.items) item.dependentName,
  ]);
}

ContractSignatureCardView? contractSignatureCardOf(
  AppLocalizations l10n, {
  required ContractSignatureView view,
  required Contract contract,
  required ContractViewer viewer,
  required DateTime now,
}) {
  final signature = contract.signature;
  if (signature == null) return null;
  final isClient = viewer == ContractViewer.client;
  final deadline = signature.deadlineAt;
  final deadlineText = deadline == null
      ? null
      : formatDayAndTime(l10n, deadline);
  final hoursLeft = deadline == null
      ? null
      : formatHoursLeft(l10n, now, deadline);
  final isUrgent = deadline != null && isDeadlineUrgent(now, deadline);
  final students = contractStudentsOf(l10n, contract);
  final clientFirstName = firstNameOf(contract.clientName);
  final awaitingYourSignature = ContractSignatureCardView(
    tone: ContractSignatureCardTone.neutral,
    mark: ContractSignatureMark.draw,
    title: l10n.contractStatusAwaitingYourSignature,
    message: l10n.contractStatusAwaitingYourSignatureHint,
  );
  return switch (view) {
    ContractSignatureView.none || ContractSignatureView.cancelled => null,
    ContractSignatureView.preparing ||
    ContractSignatureView.preparingSlow => awaitingYourSignature,
    ContractSignatureView.signingUnavailable =>
      isClient
          ? awaitingYourSignature
          : ContractSignatureCardView(
              tone: ContractSignatureCardTone.attention,
              mark: ContractSignatureMark.pending,
              title: l10n.contractSigningUnavailableTitle,
              message: l10n.contractSigningUnavailableDriverMessage,
            ),
    ContractSignatureView.sendFailed => ContractSignatureCardView(
      tone: ContractSignatureCardTone.attention,
      mark: ContractSignatureMark.sendFailed,
      title: l10n.contractSendFailedTitle,
      message: sendFailedMessageOf(l10n, signature.sendFailureCode),
    ),
    ContractSignatureView.yourTurn =>
      isClient
          ? ContractSignatureCardView(
              tone: ContractSignatureCardTone.neutral,
              mark: ContractSignatureMark.draw,
              title: l10n.contractStatusAwaitingYourSignature,
              message: deadlineText == null
                  ? l10n.contractStatusAwaitingYourSignatureHint
                  : l10n.contractSignatureYourTurnClientMessage(deadlineText),
              hoursLeft: hoursLeft,
              isUrgent: isUrgent,
            )
          : ContractSignatureCardView(
              tone: ContractSignatureCardTone.neutral,
              mark: ContractSignatureMark.draw,
              title: l10n.contractSignatureYourTurnDriverTitle,
              message: deadlineText == null
                  ? null
                  : l10n.contractSignatureYourTurnDriverMessage(
                      deadlineText,
                      students,
                    ),
              hoursLeft: hoursLeft,
              isUrgent: isUrgent,
            ),
    ContractSignatureView.waitingOther =>
      isClient
          ? ContractSignatureCardView(
              tone: ContractSignatureCardTone.neutral,
              mark: ContractSignatureMark.hourglass,
              title: l10n.contractSignatureWaitingDriverTitle,
              message: deadlineText == null
                  ? null
                  : l10n.contractSignatureWaitingDriverMessage(
                      firstNameOf(contract.driverName),
                      deadlineText,
                    ),
              hoursLeft: hoursLeft,
              isUrgent: isUrgent,
            )
          : ContractSignatureCardView(
              tone: ContractSignatureCardTone.neutral,
              mark: ContractSignatureMark.hourglass,
              title: l10n.contractSignatureWaitingClientTitle(clientFirstName),
              message: deadlineText == null
                  ? l10n.contractSignatureWaitingClientNotSent(clientFirstName)
                  : l10n.contractSignatureWaitingClientMessage(
                      clientFirstName,
                      deadlineText,
                    ),
            ),
    ContractSignatureView.confirming => ContractSignatureCardView(
      tone: ContractSignatureCardTone.info,
      mark: ContractSignatureMark.working,
      title: l10n.contractConfirmingTitle,
      message: l10n.contractConfirmingMessage,
    ),
    ContractSignatureView.confirmMissing => ContractSignatureCardView(
      tone: ContractSignatureCardTone.attention,
      mark: ContractSignatureMark.pending,
      title: l10n.contractConfirmMissingTitle,
      message: l10n.contractConfirmMissingMessage,
    ),
    ContractSignatureView.finishing => ContractSignatureCardView(
      tone: ContractSignatureCardTone.info,
      mark: ContractSignatureMark.working,
      title: l10n.contractFinishingTitle,
      message: l10n.contractFinishingMessage,
    ),
    ContractSignatureView.signed => ContractSignatureCardView(
      tone: ContractSignatureCardTone.success,
      mark: ContractSignatureMark.taskDone,
      title: l10n.contractSignedTitle,
      message: isClient
          ? l10n.contractSignedClientMessage(
              students,
              formatLongCalendarDate(l10n, contract.startsOn),
            )
          : l10n.contractSignedDriverMessage(
              contract.items.length,
              students,
              formatLongCalendarDate(l10n, contract.startsOn),
            ),
    ),
    ContractSignatureView.deadlinePassed => ContractSignatureCardView(
      tone: ContractSignatureCardTone.attention,
      mark: ContractSignatureMark.expired,
      title: l10n.contractDeadlinePassedTitle,
      message: l10n.contractDeadlinePassedMessage,
    ),
  };
}

// One line per party, in the order they sign, with the full name where the
// person is named and the first name inside a sentence (D9).
List<ContractSignatureLineView> contractSignatureLinesOf(
  AppLocalizations l10n, {
  required ContractSignatureView view,
  required Contract contract,
  required ContractViewer viewer,
  required DateTime now,
}) {
  final signature = contract.signature;
  if (signature == null ||
      view == ContractSignatureView.none ||
      view == ContractSignatureView.cancelled) {
    return const [];
  }
  return [
    for (final party in ContractViewer.values)
      contractSignatureLineOf(
        l10n,
        party: party,
        view: view,
        contract: contract,
        signature: signature,
        viewer: viewer,
        now: now,
      ),
  ];
}

ContractSignatureLineView contractSignatureLineOf(
  AppLocalizations l10n, {
  required ContractViewer party,
  required ContractSignatureView view,
  required Contract contract,
  required ContractSignature signature,
  required ContractViewer viewer,
  required DateTime now,
}) {
  final isViewer = party == viewer;
  final fullName = party == ContractViewer.client
      ? contract.clientName
      : contract.driverName;
  final name = isViewer ? l10n.contractSignatureYou : fullName;
  final signedAt = party == ContractViewer.client
      ? signature.clientSignedAt
      : signature.driverSignedAt;
  final deadline = signature.deadlineAt;
  if (signedAt != null) {
    return ContractSignatureLineView(
      avatarName: fullName,
      title: isViewer
          ? l10n.contractSignatureYouSigned
          : l10n.contractSignaturePartySigned(fullName),
      mark: ContractSignatureMark.signed,
      detail: formatDayAndTime(l10n, signedAt),
    );
  }
  if (isViewer && view == ContractSignatureView.confirming) {
    return ContractSignatureLineView(
      avatarName: fullName,
      title: name,
      mark: ContractSignatureMark.hourglass,
      detail: l10n.contractSignatureConfirming,
    );
  }
  final hasTurn =
      signatureTurnOf(signature) == party ||
      ((signature.status == SignatureStatus.notSent ||
              signature.status == SignatureStatus.sendFailed) &&
          party == ContractViewer.client);
  if (!hasTurn) {
    return ContractSignatureLineView(
      avatarName: fullName,
      title: name,
      mark: ContractSignatureMark.waiting,
      detail: viewer == ContractViewer.client
          ? l10n.contractSignatureSignsAfterYou
          : l10n.contractSignatureSignsAfter(firstNameOf(contract.clientName)),
    );
  }
  if (view == ContractSignatureView.sendFailed) {
    return ContractSignatureLineView(
      avatarName: fullName,
      title: name,
      mark: ContractSignatureMark.waiting,
    );
  }
  if (view == ContractSignatureView.deadlinePassed) {
    return ContractSignatureLineView(
      avatarName: fullName,
      title: name,
      mark: ContractSignatureMark.expired,
      detail: l10n.contractDeadlinePassedTitle,
    );
  }
  final showsHours = isViewer && view == ContractSignatureView.confirmMissing;
  return ContractSignatureLineView(
    avatarName: fullName,
    title: name,
    mark: ContractSignatureMark.hourglass,
    detail: deadline == null
        ? null
        : l10n.contractSignatureSignsBy(formatDayAndTime(l10n, deadline)),
    hoursLeft: showsHours && deadline != null
        ? formatHoursLeft(l10n, now, deadline)
        : null,
    isUrgent: showsHours && deadline != null && isDeadlineUrgent(now, deadline),
  );
}

ContractSignatureFooterView contractSignatureFooterOf({
  required ContractSignatureView view,
  required ContractViewer viewer,
}) {
  final isClient = viewer == ContractViewer.client;
  return switch (view) {
    ContractSignatureView.yourTurn ||
    ContractSignatureView.preparing ||
    ContractSignatureView.preparingSlow => const ContractSignatureFooterView(
      primary: ContractSignatureAction.review,
    ),
    ContractSignatureView.signingUnavailable =>
      isClient
          ? const ContractSignatureFooterView(
              primary: ContractSignatureAction.review,
            )
          : const ContractSignatureFooterView(),
    ContractSignatureView.confirming => const ContractSignatureFooterView(
      secondary: ContractSignatureAction.reopenSigning,
    ),
    ContractSignatureView.confirmMissing => const ContractSignatureFooterView(
      primary: ContractSignatureAction.reopenSigning,
      secondary: ContractSignatureAction.refresh,
    ),
    ContractSignatureView.finishing =>
      isClient
          ? const ContractSignatureFooterView(
              secondary: ContractSignatureAction.talkToDriver,
            )
          : const ContractSignatureFooterView(),
    ContractSignatureView.signed =>
      isClient
          ? const ContractSignatureFooterView(
              secondary: ContractSignatureAction.talkToDriver,
            )
          : const ContractSignatureFooterView(
              secondary: ContractSignatureAction.seeVanStudents,
            ),
    ContractSignatureView.none ||
    ContractSignatureView.sendFailed ||
    ContractSignatureView.waitingOther ||
    ContractSignatureView.deadlinePassed ||
    ContractSignatureView.cancelled => const ContractSignatureFooterView(),
  };
}

// Whoever just tried to sign is not offered to refuse on impulse (D6), and
// a contract never sent answers "disabled" to a refusal (D5).
bool showsSignatureRefusal({
  required ContractSignatureView view,
  required Contract contract,
  required ContractViewer viewer,
  required bool hasTriedSigning,
}) {
  final signature = contract.signature;
  if (signature == null || hasTriedSigning) return false;
  final isOfferedHere = switch (view) {
    ContractSignatureView.yourTurn ||
    ContractSignatureView.preparing ||
    ContractSignatureView.preparingSlow ||
    ContractSignatureView.sendFailed ||
    ContractSignatureView.waitingOther => true,
    _ => false,
  };
  return isOfferedHere && canViewerRefuse(signature, viewer);
}

ContractSignatureNoteView? contractSignatureNoteOf(
  AppLocalizations l10n, {
  required ContractSignatureView view,
  required Contract contract,
  required ContractViewer viewer,
  required bool showsRefusal,
}) {
  final isClient = viewer == ContractViewer.client;
  return switch (view) {
    ContractSignatureView.confirming => ContractSignatureNoteView(
      text: l10n.contractReopenSigningNote,
      mark: ContractSignatureNoteMark.help,
    ),
    ContractSignatureView.waitingOther when isClient =>
      ContractSignatureNoteView(
        text: l10n.contractWaitingDriverNote,
        mark: ContractSignatureNoteMark.info,
      ),
    ContractSignatureView.waitingOther when showsRefusal =>
      ContractSignatureNoteView(
        text: l10n.contractRefuseEarlyNote(firstNameOf(contract.clientName)),
        mark: ContractSignatureNoteMark.info,
      ),
    ContractSignatureView.finishing =>
      isClient
          ? ContractSignatureNoteView(
              text: l10n.contractFinishingClientNote,
              mark: ContractSignatureNoteMark.notifications,
            )
          : ContractSignatureNoteView(
              text: l10n.contractFinishingDriverNote(
                contract.items.length,
                contractStudentsOf(l10n, contract),
              ),
              mark: ContractSignatureNoteMark.route,
            ),
    _ => null,
  };
}

// The amendment note stays where the contract is in force or about to be
// signed (D9).
bool showsAmendmentNoteOf(ContractSignatureView view) {
  return switch (view) {
    ContractSignatureView.none ||
    ContractSignatureView.yourTurn ||
    ContractSignatureView.signed => true,
    _ => false,
  };
}
