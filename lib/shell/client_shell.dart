import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/personal_address_form_page.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_cubit.dart';
import 'package:vanep_mobile/modules/client_home/presentation/pages/client_home_tab.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/helpers/client_van_chat_launcher.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_vans_page.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/pages/conversations_inbox_tab.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependents_page.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/widgets/push_navigation_listener.dart';
import 'package:vanep_mobile/shell/client_bottom_nav.dart';
import 'package:vanep_mobile/shell/shell_account_drawer.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const clientShellHomeTabIndex = 0;

const clientShellVansTabIndex = 1;

const clientShellConversationsTabIndex = 2;

const clientShellDependentsTabIndex = 3;

class ClientShell extends StatefulWidget {
  const ClientShell({
    required this.profile,
    required this.openDriverSearch,
    required this.openDriverProfile,
    required this.openConversationChat,
    required this.openClientProposals,
    required this.openClientContracts,
    required this.openFamilyInvite,
    required this.openProposalDetail,
    required this.openNegotiationChat,
    required this.openPushChat,
    required this.openPushProposal,
    required this.openContract,
    required this.openPersonalData,
    required this.openVanepSupport,
    super.key,
  });

  final UserProfile profile;

  final Future<void> Function(BuildContext context) openDriverSearch;

  final Future<void> Function(BuildContext context, String driverToken)
  openDriverProfile;

  final Future<void> Function(BuildContext context, Conversation conversation)
  openConversationChat;

  final Future<void> Function(BuildContext context) openClientProposals;
  final Future<void> Function(BuildContext context) openClientContracts;
  final Future<void> Function(BuildContext context) openFamilyInvite;

  final Future<void> Function(
    BuildContext context,
    ClientServiceRequest request,
  )
  openProposalDetail;

  final Future<void> Function(
    BuildContext context,
    ClientServiceRequest request,
  )
  openNegotiationChat;

  final Future<void> Function(BuildContext context, ChatPushTarget target)
  openPushChat;

  final Future<void> Function(BuildContext context, String proposalToken)
  openPushProposal;

  final Future<void> Function(BuildContext context, String contractToken)
  openContract;

  final Future<void> Function(BuildContext context) openPersonalData;
  final Future<void> Function(BuildContext context) openVanepSupport;

  @override
  State<ClientShell> createState() => ClientShellState();
}

class ClientShellState extends State<ClientShell> {
  final scaffoldKey = GlobalKey<ScaffoldState>();

  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final displayName = widget.profile.name ?? widget.profile.email ?? '';
    final vanActions = buildVanActions(context);

    return PushNavigationListener(
      openTarget: openPushTarget,
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: context.palette.surface,
        drawer: ShellAccountDrawer(profile: widget.profile),
        onDrawerChanged: (isOpened) => refreshAccountWhenDrawerOpens(
          context,
          widget.profile,
          isOpened: isOpened,
        ),
        body: IndexedStack(
          index: selectedIndex,
          children: [
            ClientHomeTab(
              displayName: displayName,
              onMenuTapped: () => scaffoldKey.currentState?.openDrawer(),
              onNotificationsTapped: () => openNotifications(context),
              onFindVanTapped: () => widget.openDriverSearch(context),
              onAddAddressTapped: () => openAddressFormFromHome(context),
              onAddDependentTapped: () =>
                  selectShellTab(clientShellDependentsTabIndex),
              onProposalsTapped: () => widget.openClientProposals(context),
              onContractsTapped: () => widget.openClientContracts(context),
              onDriverInviteTapped: () => _openFamilyInvite(context),
              onProposalTapped: (request) =>
                  openProposalAndReloadHome(context, request),
              onNegotiationChatTapped: (request) =>
                  widget.openNegotiationChat(context, request),
            ),
            ClientVansPage(actions: vanActions),
            ConversationsInboxTab(
              viewerSide: ConversationParticipant.client,
              onConversationTapped: (conversation) =>
                  widget.openConversationChat(context, conversation),
            ),
            DependentsPage(vanActions: vanActions),
          ],
        ),
        bottomNavigationBar: ClientBottomNav(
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
    // is already open (a chat, the proposals) does not stack it again.
    Navigator.of(context).popUntil((route) => route.isFirst);
    switch (target) {
      case ChatPushTarget():
        await widget.openPushChat(context, target);
      case ProposalPushTarget(:final proposalToken?):
        final homeCubit = context.read<ClientHomeCubit>();
        await widget.openPushProposal(context, proposalToken);
        if (!homeCubit.isClosed) await homeCubit.loadHome();
      case ProposalPushTarget() || ServiceRequestPushTarget():
        await widget.openClientProposals(context);
      case ContractPushTarget():
        selectShellTab(clientShellVansTabIndex);
      case FamilyInvitePushTarget():
        // TODO(VAN-142): open the invite with the link's code filled in.
        await _openFamilyInvite(context);
      case DriverStatusPushTarget() ||
          DriverDocumentsPushTarget() ||
          HomePushTarget():
        selectShellTab(clientShellHomeTabIndex);
    }
  }

  void selectShellTab(int index) {
    setState(() => selectedIndex = index);
    if (index == clientShellHomeTabIndex) {
      context.read<ClientHomeCubit>().loadHome();
    }
    if (index == clientShellVansTabIndex) {
      context.read<ClientVansCubit>().loadVans();
    }
    if (index == clientShellConversationsTabIndex) {
      context.read<ConversationsInboxCubit>().loadConversations();
    }
    if (index == clientShellDependentsTabIndex) {
      context.read<DependentsCubit>().loadDependents();
    }
  }

  Future<void> _openFamilyInvite(BuildContext context) async {
    final homeCubit = context.read<ClientHomeCubit>();
    final vansCubit = context.read<ClientVansCubit>();
    await widget.openFamilyInvite(context);
    await Future.wait([homeCubit.loadHome(), vansCubit.loadVans()]);
  }

  Future<void> openProposalAndReloadHome(
    BuildContext context,
    ClientServiceRequest request,
  ) async {
    final homeCubit = context.read<ClientHomeCubit>();
    await widget.openProposalDetail(context, request);
    await homeCubit.loadHome();
  }

  Future<void> openAddressFormFromHome(BuildContext context) async {
    final syncProfile = context.read<AuthCubit>().syncProfile;
    final homeCubit = context.read<ClientHomeCubit>();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider<PersonalDataCubit>(
          create: (_) => getIt<PersonalDataCubit>(param1: syncProfile)..load(),
          child: const PersonalAddressFormPage(),
        ),
      ),
    );
    await homeCubit.loadHome();
  }

  // What the family does on the other screens changes the vans, so they are
  // loaded again on the way back.
  ClientVanActions buildVanActions(BuildContext context) {
    final vansCubit = context.read<ClientVansCubit>();
    Future<void> openAndReloadVans(Future<void> screen) async {
      await screen;
      if (!vansCubit.isClosed) await vansCubit.loadVans();
    }

    return ClientVanActions(
      onSearchVans: () => openAndReloadVans(widget.openDriverSearch(context)),
      onChat: (van) => openAndReloadVans(_openChatWithDriver(van)),
      onOpenContract: (contractToken) =>
          openAndReloadVans(widget.openContract(context, contractToken)),
      onOpenDriverProfile: (driverToken) =>
          openAndReloadVans(widget.openDriverProfile(context, driverToken)),
      onOpenPersonalData: () =>
          openAndReloadVans(widget.openPersonalData(context)),
      onTalkToVanep: () => widget.openVanepSupport(context),
    );
  }

  Future<void> _openChatWithDriver(ClientVan van) async {
    final target = await resolveConversationForClientVan(context, van);
    if (!mounted) return;
    if (target == null) {
      final l10n = AppLocalizations.of(context)!;
      VanepFeedback.showInfo(context, l10n.clientVansNoConversationYet);
      return;
    }
    await widget.openConversationChat(context, target);
  }
}
