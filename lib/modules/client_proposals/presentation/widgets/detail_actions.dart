import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/cancel_request_sheet.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

typedef ProposalActionCallback = Future<bool> Function(
  ClientServiceRequest request,
  Proposal proposal,
);

class ProposalDetailActions {
  const ProposalDetailActions({
    required this.onChat,
    required this.onAskAdjustment,
    required this.onDecline,
    required this.onAccepted,
    required this.onOpenPersonalAddress,
    required this.onOpenContract,
    required this.onOpenContracts,
    required this.onSearchDriver,
    required this.onAskAgain,
    required this.onOpenNegotiation,
  });

  final void Function(ClientServiceRequest request) onChat;
  final ProposalActionCallback onAskAdjustment;

  // True when the negotiation may have changed and has to be read again.
  final ProposalActionCallback onDecline;
  final void Function(ClientServiceRequest request, Proposal proposal)
  onAccepted;
  final Future<void> Function() onOpenPersonalAddress;
  final ValueChanged<String> onOpenContract;

  // For the contract with another driver, which the negotiation does not name.
  final VoidCallback onOpenContracts;
  final VoidCallback onSearchDriver;

  // A new request to the same driver.
  final ValueChanged<ClientServiceRequest> onAskAgain;
  final ValueChanged<ClientServiceRequest> onOpenNegotiation;
}

Future<void> confirmCancelDetailRequest(
  BuildContext context,
  ClientServiceRequest request,
) async {
  final cubit = context.read<ProposalDetailCubit>();
  final confirmed = await showCancelRequestSheet(
    context,
    driverName: request.driverName,
  );
  if (confirmed) await cubit.cancelRequest();
}

// What to do after a negotiation ended without a contract.
class NextNegotiationButtons extends StatelessWidget {
  const NextNegotiationButtons({
    required this.onSearchDriver,
    this.askAgainLabel,
    this.onAskAgain,
    this.asksAgainFirst = false,
    this.onChat,
    super.key,
  }) : assert((askAgainLabel == null) == (onAskAgain == null));

  final VoidCallback onSearchDriver;
  final String? askAgainLabel;
  final VoidCallback? onAskAgain;

  // The same driver is the likely next step, as when a proposal expired.
  final bool asksAgainFirst;

  // While the same driver can still answer, a new request is refused.
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final searchLabel = l10n.detailSearchOtherDriver;
    final askAgainLabel = this.askAgainLabel;
    return Column(
      spacing: 10,
      children: [
        if (askAgainLabel != null && asksAgainFirst)
          VanepPrimaryButton(
            label: askAgainLabel,
            leadingIcon: Icons.replay,
            onPressed: onAskAgain,
          ),
        if (asksAgainFirst)
          VanepSecondaryButton(
            label: searchLabel,
            icon: Icons.search,
            onPressed: onSearchDriver,
          )
        else
          VanepPrimaryButton(
            label: searchLabel,
            leadingIcon: Icons.search,
            onPressed: onSearchDriver,
          ),
        if (askAgainLabel != null && !asksAgainFirst)
          VanepSecondaryButton(
            label: askAgainLabel,
            icon: Icons.replay,
            onPressed: onAskAgain,
          ),
        if (onChat != null)
          VanepSecondaryButton(
            label: l10n.clientProposalsChat,
            icon: Icons.chat_bubble_outline,
            onPressed: onChat,
          ),
      ],
    );
  }
}
