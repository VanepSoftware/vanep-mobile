import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/pages/conversations_inbox_tab.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver/presentation/navigation/linked_driver_home_navigation.dart';
import 'package:vanep_mobile/modules/driver/presentation/pages/driver_home_tab.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_proposals_tab.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_central_tab.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/widgets/push_navigation_listener.dart';
import 'package:vanep_mobile/shell/driver_home_navigation.dart';
import 'package:vanep_mobile/shell/driver_bottom_nav.dart';
import 'package:vanep_mobile/shell/push_proposal_opening.dart';
import 'package:vanep_mobile/shell/shell_account_drawer.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const driverShellHomeTabIndex = 0;

const driverShellVansTabIndex = 1;

const driverShellProposalsTabIndex = 2;

const driverShellConversationsTabIndex = 3;

class DriverShell extends StatefulWidget {
  const DriverShell({
    required this.profile,
    required this.openServiceAreas,
    required this.openMyVans,
    required this.openVanRegistration,
    required this.openVanStudents,
    required this.openVanDocuments,
    required this.openDocuments,
    required this.openPersonalData,
    required this.openPersonalAddress,
    required this.openProfessionalData,
    required this.openConversationChat,
    required this.proposalsActions,
    required this.openPushChat,
    required this.findProposal,
    required this.openNegotiation,
    required this.openContract,
    super.key,
  });

  final UserProfile profile;

  final Future<void> Function(BuildContext context) openServiceAreas;

  final Future<void> Function(BuildContext context) openMyVans;

  final Future<void> Function(BuildContext context) openVanRegistration;

  final Future<void> Function(BuildContext context, DriverVan van)
  openVanStudents;

  final Future<void> Function(BuildContext context, DriverVan van)
  openVanDocuments;

  /// M0: personal or van documents.
  final Future<void> Function(BuildContext context) openDocuments;

  final Future<void> Function(BuildContext context) openPersonalData;

  final Future<void> Function(BuildContext context) openPersonalAddress;

  final Future<void> Function(BuildContext context) openProfessionalData;

  final Future<void> Function(BuildContext context, Conversation conversation)
  openConversationChat;

  final DriverProposalsTabActions proposalsActions;

  final OpenPushChat openPushChat;

  final FindPushProposal findProposal;

  final Future<void> Function(BuildContext context, String requestToken)
  openNegotiation;

  final Future<void> Function(BuildContext context, String contractToken)
  openContract;

  @override
  State<DriverShell> createState() => DriverShellState();
}

class DriverShellState extends State<DriverShell> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  int selectedIndex = 0;

  int receivedTargets = 0;

  Future<void> openProfessionalDataThenRefreshCentral(
    BuildContext drawerContext,
  ) async {
    await widget.openProfessionalData(drawerContext);
    if (!mounted) return;
    await context.read<VanCentralCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final displayName = widget.profile.name ?? widget.profile.email ?? '';

    return PushNavigationListener(
      openTarget: openPushTarget,
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: context.palette.surface,
        drawer: ShellAccountDrawer(
          profile: widget.profile,
          openProfessionalData: openProfessionalDataThenRefreshCentral,
        ),
        onDrawerChanged: (isOpened) => refreshAccountWhenDrawerOpens(
          context,
          widget.profile,
          isOpened: isOpened,
        ),
        body: IndexedStack(
          index: selectedIndex,
          children: [
            DriverHomeTab(
              displayName: displayName,
              navigation: linkedHomeNavigation(context),
              onMenuTapped: () => scaffoldKey.currentState?.openDrawer(),
              onNotificationsTapped: () => openNotifications(context),
            ),
            VanCentralTab(
              onRegisterVan: () => widget.openVanRegistration(context),
              onOpenVanDetails: () => widget.openMyVans(context),
              onOpenServiceAreas: () => widget.openServiceAreas(context),
              onOpenStudents: (van) => widget.openVanStudents(context, van),
              onOpenVanDocuments: (van) =>
                  widget.openVanDocuments(context, van),
              onOpenComingSoon: (title) => openComingSoonPage(
                context,
                title: title,
                message: l10n.comingSoon,
              ),
            ),
            DriverProposalsTab(actions: widget.proposalsActions),
            ConversationsInboxTab(
              viewerSide: ConversationParticipant.driver,
              onConversationTapped: (conversation) =>
                  widget.openConversationChat(context, conversation),
            ),
          ],
        ),
        bottomNavigationBar: DriverBottomNav(
          currentIndex: selectedIndex,
          onDestinationSelected: selectShellTab,
        ),
      ),
    );
  }

  Future<void> openPushTarget(
    BuildContext context,
    PushNavigationTarget target,
  ) async {
    // Every target opens from the shell's root, so a link to the screen that
    // is already open (a chat, a negotiation) does not stack it again.
    Navigator.of(context).popUntil((route) => route.isFirst);
    final targetNumber = ++receivedTargets;
    bool isReplaced() => targetNumber != receivedTargets;
    switch (target) {
      case ChatPushTarget():
        await widget.openPushChat(context, target, isReplaced);
      case ServiceRequestPushTarget(:final requestToken):
        await widget.openNegotiation(context, requestToken);
      case ProposalPushTarget(:final proposalToken?):
        await openNegotiationOfProposal(
          context,
          proposalToken,
          findProposal: widget.findProposal,
          openNegotiation: widget.openNegotiation,
          isReplaced: isReplaced,
        );
      case ContractPushTarget(:final contractToken?):
        await widget.openContract(context, contractToken);
      case ProposalPushTarget() || ContractPushTarget():
        selectShellTab(driverShellProposalsTabIndex);
      case DriverStatusPushTarget() ||
          DriverDocumentsPushTarget() ||
          FamilyInvitePushTarget() ||
          HomePushTarget():
        selectShellTab(driverShellHomeTabIndex);
    }
  }

  ShellDriverHomeNavigation linkedHomeNavigation(BuildContext context) =>
      ShellDriverHomeNavigation(
        context,
        destinations: DriverHomeDestinations(
          openDocuments: widget.openDocuments,
          openPersonalData: widget.openPersonalData,
          openPersonalAddress: widget.openPersonalAddress,
          openVanRegistration: widget.openVanRegistration,
          openMyVans: widget.openMyVans,
          openServiceAreas: widget.openServiceAreas,
        ),
        onReturn: context.read<DriverHomeCubit>().refresh,
        openVanStudents: widget.openVanStudents,
        onVanMissing: () => selectShellTab(driverShellVansTabIndex),
      );

  void selectShellTab(int index) {
    setState(() => selectedIndex = index);
    if (index == driverShellProposalsTabIndex) {
      context.read<DriverNegotiationsCubit>().load();
    } else if (index == driverShellConversationsTabIndex) {
      context.read<ConversationsInboxCubit>().loadConversations();
    }
  }
}
