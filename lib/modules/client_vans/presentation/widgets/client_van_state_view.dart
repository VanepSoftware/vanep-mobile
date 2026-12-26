import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/deadline_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/helpers/client_van_call_launcher.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_state_card.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

VanepIllustration buildStateIllustration(VanepIllustrationAsset asset) =>
    VanepIllustration(
      asset: asset,
      width: ClientVanStateCard.illustrationWidth,
    );

class ClientVanNegotiatingView extends StatelessWidget {
  const ClientVanNegotiatingView({
    required this.van,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ClientVanStateCard(
      illustration: buildStateIllustration(
        VanepIllustrationAsset.contractPreparing,
      ),
      title: l10n.clientVanNegotiatingTitle,
      message: l10n.clientVanNegotiatingMessage,
      mainStep: chatStepOf(l10n, van, actions),
    );
  }
}

ClientVanStep chatStepOf(
  AppLocalizations l10n,
  ClientVan van,
  ClientVanActions actions,
) {
  return ClientVanStep(
    label: l10n.clientVanChatWith(firstNameOf(van.driver.name)),
    icon: Icons.chat_bubble_outline_rounded,
    onTap: () => actions.onChat(van),
  );
}

// Everything between the accepted proposal and the signed contract, and what
// stops a contract that was running.
class ClientVanContractStateView extends StatelessWidget {
  const ClientVanContractStateView({
    required this.van,
    required this.contract,
    required this.stage,
    required this.now,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final Contract contract;
  final ClientVanStage stage;
  final DateTime now;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final driverName = firstNameOf(van.driver.name);
    final passengers = clientVanPassengerNames(l10n, van);
    final chat = chatStepOf(l10n, van, actions);
    final seeContract = ClientVanStep(
      label: l10n.contractBlockedViewContract,
      onTap: () => actions.onOpenContract(contract.token),
    );
    final deadlineAt = contract.signature?.deadlineAt;
    final deadline = deadlineAt == null
        ? null
        : formatRelativeDeadline(l10n, now, deadlineAt);

    return switch (stage) {
      ClientVanStage.yourSignature => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractSigning,
        ),
        title: l10n.clientVanSignTitle,
        message: deadline == null
            ? l10n.clientVanSignMessage(passengers)
            : l10n.clientVanSignMessageUntil(deadline, passengers),
        mainStep: ClientVanStep(
          label: l10n.clientHomeReviewAndSign,
          onTap: () => actions.onOpenContract(contract.token),
        ),
        otherStep: chat,
      ),
      ClientVanStage.driverSignature => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractWaiting,
        ),
        title: l10n.clientVanDriverSignTitle(driverName),
        message: deadline == null
            ? l10n.clientVanDriverSignMessage
            : l10n.clientVanDriverSignMessageUntil(deadline),
        otherStep: chat,
      ),
      ClientVanStage.deadlinePassed => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractWaiting,
        ),
        title: l10n.clientVanDeadlinePassedTitle,
        message: l10n.contractDeadlinePassedMessage,
        otherStep: chat,
      ),
      ClientVanStage.finishing => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractSigning,
        ),
        title: l10n.contractFinishingTitle,
        message: l10n.contractFinishingMessage,
        otherStep: chat,
      ),
      ClientVanStage.emailProblem => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.emailProblem,
        ),
        title: l10n.clientVanEmailTitle,
        message: l10n.clientVanEmailMessage,
        mainStep: ClientVanStep(
          label: l10n.contractBlockedViewPersonalData,
          onTap: actions.onOpenPersonalData,
        ),
        otherStep: ClientVanStep(
          label: l10n.clientVanTalkToSupport,
          onTap: actions.onTalkToVanep,
        ),
      ),
      ClientVanStage.blocked => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractPreparing,
        ),
        title: l10n.contractBlockedOtherPartyTitle,
        message: l10n.clientVanBlockedMessage,
        mainStep: seeContract,
        otherStep: chat,
      ),
      ClientVanStage.suspended => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.transportSuspended,
        ),
        title: l10n.clientVanSuspendedTitle,
        message: l10n.clientVanSuspendedMessage(
          van.passengers.length,
          passengers,
          driverName,
        ),
        mainStep: chat,
        otherStep: switch (callablePhoneOf(van.driver)) {
          null => null,
          final phone => ClientVanStep(
            label: l10n.clientVanCall,
            icon: Icons.phone_outlined,
            onTap: () => callDriver(context, phone),
          ),
        },
      ),
      ClientVanStage.closed => ClientVanStateCard(
        illustration: ClosingDayIllustration(day: closingDayOf(contract)),
        title: l10n.clientVanClosedTitle,
        message: l10n.clientVanClosedMessage(
          formatDayOfMonth(l10n, closingDayOf(contract)),
        ),
        mainStep: ClientVanStep(
          label: l10n.clientVanAskNewQuote,
          onTap: () => actions.onOpenDriverProfile(van.driver.token),
        ),
        otherStep: ClientVanStep(
          label: l10n.clientVanSearchAnother,
          onTap: actions.onSearchVans,
        ),
      ),
      _ => ClientVanStateCard(
        illustration: buildStateIllustration(
          VanepIllustrationAsset.contractPreparing,
        ),
        title: l10n.clientVanPreparingTitle,
        otherStep: chat,
      ),
    };
  }
}
