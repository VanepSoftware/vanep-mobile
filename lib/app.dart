import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/driver_negotiation_detail.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_arguments.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiation_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/other_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_negotiation_page.dart';

import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:vanep_mobile/core/design_system/vanep_scroll_behavior.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/domain/document_type.dart';
import 'package:vanep_mobile/core/formatters/document_type_label.dart';
import 'package:vanep_mobile/core/media/file_saver.dart';
import 'package:vanep_mobile/core/network/api_image_loader.dart';
import 'package:vanep_mobile/core/network/api_image_provider.dart';
import 'package:vanep_mobile/core/phone/phone_call_launcher.dart';
import 'package:vanep_mobile/core/places/place_autocomplete_controller.dart';
import 'package:vanep_mobile/core/result/result.dart';
import 'package:vanep_mobile/core/share/file_sharer.dart';
import 'package:vanep_mobile/core/share/text_sharer.dart';
import 'package:vanep_mobile/core/ui/vanep_auto_refresh.dart';
import 'package:vanep_mobile/core/ui/vanep_brand_splash.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_intro_gate.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_upgrade_wall.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_students_cubit.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_van_selector_cubit.dart';
import 'package:vanep_mobile/modules/assistant/presentation/guards/assistant_route_guard.dart';
import 'package:vanep_mobile/modules/auth/domain/value_objects/user_type.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/login_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/personal_data_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/login_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/personal_address_form_page.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/personal_data_page.dart';
import 'package:vanep_mobile/modules/client_home/presentation/cubit/client_home_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/proposal_adjustment_form.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/client_proposals_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_adjustment_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_decline_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/proposal_detail_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/student_proposals_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/client_proposals_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_accepted_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_adjustment_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/proposal_detail_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/pages/quote_request_page.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_actions.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposal_decline_sheet.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/student_proposals_section.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/contracts/contracts_container.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_list_group.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_group_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_refusal_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_signing_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_document_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_signing_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/client_contracts_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_clauses_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_pdf_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_read_only_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_review_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_lifecycle.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_refusal_sheet.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation.dart';
import 'package:vanep_mobile/modules/conversations/domain/entities/conversation_message.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/list_my_conversations.dart';
import 'package:vanep_mobile/modules/conversations/domain/usecases/watch_negotiation_changes.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/chat_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/conversations_inbox_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/cubit/negotiation_timeline_cubit.dart';
import 'package:vanep_mobile/modules/conversations/presentation/formatters/conversation_labels.dart';
import 'package:vanep_mobile/modules/conversations/presentation/pages/chat_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/pages/dependent_wizard_page.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/document_action.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/document_groups.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/document_file_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/document_submission_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/driver_compliance_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/pages/document_detail_page.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/pages/document_image_page.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/pages/document_submission_flow_page.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/pages/personal_documents_page.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/pages/vehicle_documents_page.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/widgets/document_source_sheet.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/widgets/driver_documents_sheet.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_cubit.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/cubit/professional_data_edit_cubit.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/pages/professional_data_edit_page.dart';
import 'package:vanep_mobile/modules/driver_professional_data/presentation/pages/professional_data_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/keep_proposal_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/request_decline_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/driver_proposals_tab.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/pages/proposal_composer_page.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_adjustment_view.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/keep_proposal_sheet.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/request_decline_sheet.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/cubit/driver_search_cubit.dart';
import 'package:vanep_mobile/modules/driver_search/presentation/pages/driver_search_page.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/cubit/driver_service_areas_cubit.dart';
import 'package:vanep_mobile/modules/driver_service_areas/presentation/pages/driver_service_areas_page.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/domain/entities/driver_student.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/unlinked_passenger_form_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_student_detail_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/cubit/van_students_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/unlinked_passenger_form_page.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_student_detail_page.dart';
import 'package:vanep_mobile/modules/driver_van_students/presentation/pages/van_students_page.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/usecases/list_my_vans.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_cubit.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/pages/driver_van_registration_page.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/pages/driver_vans_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_profile_page.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/cubit/family_invite_cubit.dart';
import 'package:vanep_mobile/modules/family_invite/presentation/pages/family_invite_page.dart';
import 'package:vanep_mobile/modules/feature_flags/presentation/cubit/feature_flags_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_client_proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/usecases/find_driver_proposal.dart';
import 'package:vanep_mobile/modules/profile/presentation/cubit/profile_summary_cubit.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/cubit/push_navigation_cubit.dart';
import 'package:vanep_mobile/modules/settings/domain/value_objects/theme_preference.dart';
import 'package:vanep_mobile/modules/settings/presentation/cubit/theme_preference_cubit.dart';
import 'package:vanep_mobile/modules/settings/presentation/mappers/theme_mode_mapper.dart';
import 'package:vanep_mobile/shell/assistant_shell.dart';
import 'package:vanep_mobile/shell/client_shell.dart';
import 'package:vanep_mobile/shell/driver_shell.dart';

class VanepApp extends StatelessWidget {
  const VanepApp({
    required this.initialThemePreference,
    this.minAppVersion,
    super.key,
  });

  final ThemePreference initialThemePreference;

  /// Blocks the app below this version (see [VanepUpgradeWall]).
  final String? minAppVersion;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<ApiImageLoader>.value(
      value: getIt<ApiImageLoader>(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(
            create: (_) => getIt<AuthCubit>()..checkSession(),
          ),
          BlocProvider<ThemePreferenceCubit>(
            create: (_) =>
                getIt<ThemePreferenceCubit>(param1: initialThemePreference),
          ),
          BlocProvider<FeatureFlagsCubit>.value(
            value: getIt<FeatureFlagsCubit>(),
          ),
          BlocProvider<PushNavigationCubit>.value(
            value: getIt<PushNavigationCubit>(),
          ),
        ],
        child:
            BlocSelector<
              ThemePreferenceCubit,
              ThemePreferenceState,
              ThemePreference
            >(
              selector: (state) => state.preference,
              builder: (context, themePreference) => MaterialApp(
                navigatorObservers: [
                  pageRouteObserver,
                  AssistantRouteGuard(
                    isAssistant: () {
                      final state = context.read<AuthCubit>().state;
                      return state is AuthAuthenticated &&
                          state.session.profile.type == UserType.assistant;
                    },
                  ),
                ],
                onGenerateRoute: (settings) =>
                    AssistantRouteGuard.isRestricted(settings.name)
                    ? MaterialPageRoute<void>(
                        settings: settings,
                        builder: (_) => const SizedBox.shrink(),
                      )
                    : null,
                onGenerateTitle: (context) =>
                    AppLocalizations.of(context)!.appTitle,
                debugShowCheckedModeBanner: false,
                scrollBehavior: const VanepScrollBehavior(),
                theme: VanepTheme.light(),
                darkTheme: VanepTheme.dark(),
                themeMode: themeModeFor(themePreference),
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: AppLocalizations.supportedLocales,
                home: VanepUpgradeWall(
                  minAppVersion: minAppVersion,
                  child: const VanepIntroGate(child: AuthGate()),
                ),
              ),
            ),
      ),
    );
  }
}

Widget withAutoRefresh({
  required void Function(BuildContext context) onRefresh,
  required Widget child,
}) {
  return VanepAutoRefresh(
    changes: getIt<WatchNegotiationChanges>()(),
    onRefresh: onRefresh,
    child: child,
  );
}

void refreshClientShell(BuildContext context) {
  context.read<ClientHomeCubit>().loadHome();
  context.read<ClientVansCubit>().loadVans();
}

// The lists load when their tab opens; before that there is nothing to renew.
void refreshDriverShell(BuildContext context) {
  final negotiations = context.read<DriverNegotiationsCubit>();
  if (negotiations.state.negotiations != null) {
    negotiations.load(isSilent: true);
  }
  final contracts = context.read<ContractsOverviewCubit>();
  if (contracts.state.status != ContractsOverviewStatus.idle) {
    contracts.load(isSilent: true);
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (previous, current) =>
          (current is AuthAuthenticated && previous is! AuthAuthenticated) ||
          (current is AuthUnauthenticated && previous is AuthAuthenticated),
      listener: (context, _) =>
          Navigator.of(context).popUntil((route) => route.isFirst),
      builder: (context, state) {
        return switch (state) {
          AuthUnknown() => const SplashScreen(),
          AuthAuthenticated(:final session) => switch (session.profile.type) {
            UserType.driver => MultiBlocProvider(
              providers: [
                BlocProvider<DriverHomeCubit>(
                  create: (_) => getIt<DriverHomeCubit>(),
                ),
                BlocProvider<ProfileSummaryCubit>(
                  create: (_) => getIt<ProfileSummaryCubit>(),
                ),
                BlocProvider<ConversationsInboxCubit>(
                  create: (_) => getIt<ConversationsInboxCubit>(),
                ),
                BlocProvider<VanCentralCubit>(
                  create: (_) => getIt<VanCentralCubit>()..load(),
                ),
                BlocProvider<DriverNegotiationsCubit>(
                  create: (_) => getIt<DriverNegotiationsCubit>(),
                ),
                BlocProvider<ContractsOverviewCubit>(
                  create: (_) => getIt<ContractsOverviewCubit>(),
                ),
              ],
              child: withAutoRefresh(
                onRefresh: refreshDriverShell,
                child: DriverShell(
                  profile: session.profile,
                  openServiceAreas: openDriverServiceAreas,
                  openMyVans: openDriverVans,
                  openVanRegistration: openDriverVanRegistration,
                  openVanStudents: openDriverVanStudents,
                  openVanDocuments: (context, van) =>
                      openDriverVanDocuments(context, van: van),
                  openDocuments: openDriverDocuments,
                  openPersonalData: (context) =>
                      openPersonalDataPage(context, const PersonalDataPage()),
                  openPersonalAddress: openPersonalAddressForm,
                  openProfessionalData: openDriverProfessionalData,
                  openConversationChat: (context, conversation) =>
                      openInboxConversation(
                        context,
                        conversation,
                        viewerSide: ConversationParticipant.driver,
                      ),
                  proposalsActions: DriverProposalsTabActions(
                    onOpenNegotiation: (requestToken) =>
                        openDriverNegotiation(context, requestToken),
                    onOpenContract: (token) =>
                        openDriverContract(context, token),
                    onOpenContractGroup: (group) => openContractGroup(
                      context,
                      group,
                      viewer: ContractViewer.driver,
                    ),
                  ),
                  openPushChat: (context, target, isReplaced) =>
                      openPushChatTarget(
                        context,
                        target,
                        viewerSide: ConversationParticipant.driver,
                        isReplaced: isReplaced,
                      ),
                  findProposal: findDriverPushProposal,
                  openNegotiation: openDriverNegotiation,
                  openContract: openDriverContract,
                ),
              ),
            ),
            UserType.assistant => MultiBlocProvider(
              providers: [
                BlocProvider<AssistantVanSelectorCubit>(
                  create: (_) => getIt<AssistantVanSelectorCubit>()..loadVans(),
                ),
                BlocProvider<AssistantStudentsCubit>(
                  create: (_) => getIt<AssistantStudentsCubit>(),
                ),
                BlocProvider<ProfileSummaryCubit>(
                  create: (_) => getIt<ProfileSummaryCubit>(),
                ),
              ],
              child: AssistantShell(profile: session.profile),
            ),
            _ => MultiBlocProvider(
              providers: [
                BlocProvider<DriversCubit>(
                  create: (_) => getIt<DriversCubit>()..loadRecentDrivers(),
                ),
                BlocProvider<ProfileSummaryCubit>(
                  create: (_) => getIt<ProfileSummaryCubit>(),
                ),
                BlocProvider<DriverSearchCubit>(
                  create: (_) => getIt<DriverSearchCubit>(),
                ),
                BlocProvider<DependentsCubit>(
                  create: (_) => getIt<DependentsCubit>(),
                ),
                BlocProvider<ConversationsInboxCubit>(
                  create: (_) => getIt<ConversationsInboxCubit>(),
                ),
                BlocProvider<ClientHomeCubit>(
                  create: (_) => getIt<ClientHomeCubit>()..loadHome(),
                ),
                BlocProvider<ClientVansCubit>(
                  create: (_) => getIt<ClientVansCubit>()..loadVans(),
                ),
              ],
              child: withAutoRefresh(
                onRefresh: refreshClientShell,
                child: ClientShell(
                  profile: session.profile,
                  openDriverSearch: openDriverSearch,
                  openDriverProfile: openDriverProfile,
                  openConversationChat: (context, conversation) =>
                      openInboxConversation(
                        context,
                        conversation,
                        viewerSide: ConversationParticipant.client,
                      ),
                  openClientProposals: openClientProposals,
                  openClientContracts: openClientContracts,
                  findProposal: findClientPushProposal,
                  openNegotiation: openClientNegotiation,
                  openFamilyInvite: openFamilyInvite,
                  openProposalDetail: openProposalDetail,
                  openNegotiationChat: openClientNegotiationChat,
                  openContract: openContract,
                  openPersonalData: (context) =>
                      openPersonalDataPage(context, const PersonalDataPage()),
                  openVanepSupport: (context) => openVanepSupport(
                    context,
                    title: AppLocalizations.of(context)!.contractTalkToSupport,
                  ),
                  openPushChat: (context, target, isReplaced) =>
                      openPushChatTarget(
                        context,
                        target,
                        viewerSide: ConversationParticipant.client,
                        isReplaced: isReplaced,
                      ),
                ),
              ),
            ),
          },
          _ => BlocProvider<LoginCubit>(
            create: (context) => getIt<LoginCubit>(
              param1: context.read<AuthCubit>().startSession,
            ),
            child: const LoginPage(),
          ),
        };
      },
    );
  }
}

Future<void> openDriverSearch(BuildContext context) async {
  final autocomplete = getIt<PlaceAutocompleteController>();
  await Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/search'),
      builder: (_) => BlocProvider<DriverSearchCubit>(
        create: (_) => getIt<DriverSearchCubit>()..loadRecommended(),
        child: DriverSearchPage(
          autocomplete: autocomplete,
          onDriverSelected: (driverToken) =>
              openDriverProfile(context, driverToken),
          onQuoteRequested: (driverToken) =>
              openQuoteRequest(context, driverToken),
        ),
      ),
    ),
  );
  autocomplete.dispose();
}

Route<void> clientProposalsRoute(BuildContext context) {
  return rolePageRoute<void>(
    context: context,
    settings: const RouteSettings(name: '/proposals'),
    builder: (_) => BlocProvider<ClientProposalsCubit>(
      create: (_) => getIt<ClientProposalsCubit>()..loadProposals(),
      child: withAutoRefresh(
        onRefresh: (context) =>
            context.read<ClientProposalsCubit>().loadProposals(),
        child: ClientProposalsPage(
          actions: ClientProposalsActions(
            onSearchVansTapped: () => openDriverSearch(context),
            onSeeProposal: (request) => openProposalDetail(context, request),
            onSeeRequest: (request) => openProposalDetail(context, request),
            onChat: (request) => openClientNegotiationChat(context, request),
            onOpenContract: (token) => openContract(context, token),
          ),
        ),
      ),
    ),
  );
}

Future<void> openFamilyInvite(BuildContext context) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/client/family-invite'),
      builder: (_) => BlocProvider<FamilyInviteCubit>(
        create: (_) => getIt<FamilyInviteCubit>(),
        child: const FamilyInvitePage(),
      ),
    ),
  );
}

Future<void> openClientProposals(BuildContext context) {
  return Navigator.of(context).push(clientProposalsRoute(context));
}

Future<void> openQuoteRequest(BuildContext context, String driverToken) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/client/quote'),
      builder: (_) => BlocProvider<QuoteRequestCubit>(
        create: (_) => getIt<QuoteRequestCubit>(param1: driverToken)..load(),
        child: QuoteRequestPage(
          actions: QuoteRequestActions(
            onCompleteStudent: (dependent, gaps) =>
                openDependentCompletionWizard(
                  context,
                  dependent: dependent,
                  gaps: gaps,
                ),
            onCompleteClientField: (field) =>
                openClientReadinessField(context, field),
            onSent: (request) {
              final navigator = Navigator.of(context);
              if (request.conversationToken != null) {
                navigator.pushReplacement(
                  clientNegotiationChatRoute(context, request),
                );
              } else {
                navigator.pushReplacement(clientProposalsRoute(context));
              }
            },
            onOpenNegotiation: (request) => request.conversationToken != null
                ? openClientNegotiationChat(context, request)
                : openProposalDetail(context, request),
          ),
        ),
      ),
    ),
  );
}

Future<void> openClientReadinessField(
  BuildContext context,
  ContractReadinessField field,
) async {
  switch (field) {
    case ContractReadinessField.phone:
      await openPersonalDataPage(context, const PersonalDataPage());
    case ContractReadinessField.address:
      await openPersonalAddressForm(context);
    default:
      return;
  }
}

Future<void> openPersonalAddressForm(BuildContext context) {
  return openPersonalDataPage(context, const PersonalAddressFormPage());
}

Future<void> openPersonalDataPage(BuildContext context, Widget page) {
  final syncProfile = context.read<AuthCubit>().syncProfile;
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/personal-data'),
      builder: (_) => BlocProvider<PersonalDataCubit>(
        create: (_) => getIt<PersonalDataCubit>(param1: syncProfile)..load(),
        child: page,
      ),
    ),
  );
}

Route<void> proposalDetailRoute(
  BuildContext context,
  String requestToken, {
  String? proposalToken,
  bool opensAccept = false,
}) {
  return rolePageRoute<void>(
    context: context,
    settings: const RouteSettings(name: '/proposals/detail'),
    builder: (_) => BlocProvider<ProposalDetailCubit>(
      create: (_) {
        final cubit = getIt<ProposalDetailCubit>(
          param1: requestToken,
          param2: proposalToken,
        );
        opensAccept ? cubit.loadAndRequestAccept() : cubit.load();
        return cubit;
      },
      child: withAutoRefresh(
        onRefresh: (context) => context.read<ProposalDetailCubit>().refresh(),
        child: ProposalDetailPage(
          actions: ProposalDetailActions(
            onChat: (request) => openClientNegotiationChat(context, request),
            onAskAdjustment: (request, proposal) =>
                openProposalAdjustment(context, request, proposal),
            onDecline: (_, proposal) => showProposalDecline(context, proposal),
            onAccepted: (request, proposal) =>
                openProposalAccepted(context, request, proposal),
            onOpenPersonalAddress: () => openPersonalAddressForm(context),
            onOpenContract: (contractToken) =>
                openContract(context, contractToken),
            onOpenContracts: () => openClientContracts(context),
            onSearchDriver: () => openDriverSearch(context),
            onAskAgain: (request) =>
                openQuoteRequest(context, request.driverToken),
            onOpenNegotiation: (request) =>
                openProposalDetail(context, request),
          ),
        ),
      ),
    ),
  );
}

Future<void> openProposalDetail(
  BuildContext context,
  ClientServiceRequest request,
) {
  return openClientNegotiation(
    context,
    request.token,
    proposalToken: request.currentProposal?.token,
  );
}

Future<void> openClientNegotiation(
  BuildContext context,
  String requestToken, {
  String? proposalToken,
}) {
  return Navigator.of(context).push(
    proposalDetailRoute(context, requestToken, proposalToken: proposalToken),
  );
}

Future<Result<NegotiationFailure, Proposal>> findClientPushProposal(
  String proposalToken,
) {
  return getIt<FindClientProposal>()(proposalToken);
}

Future<Result<NegotiationFailure, Proposal>> findDriverPushProposal(
  String proposalToken,
) {
  return getIt<FindDriverProposal>()(proposalToken);
}

Future<void> openProposalAcceptance(
  BuildContext context,
  ClientServiceRequest request,
  Proposal proposal,
) async {
  await Navigator.of(context).push(
    proposalDetailRoute(
      context,
      request.token,
      proposalToken: proposal.token,
      opensAccept: true,
    ),
  );
}

Future<bool> openProposalAdjustment(
  BuildContext context,
  ClientServiceRequest request,
  Proposal proposal,
) async {
  final asked = await Navigator.of(context).push<bool>(
    rolePageRoute<bool>(
      context: context,
      settings: const RouteSettings(name: '/proposals/adjustment'),
      builder: (_) => BlocProvider<ProposalAdjustmentCubit>(
        create: (_) => getIt<ProposalAdjustmentCubit>(
          param1: ProposalAdjustmentForm.of(proposal, request),
        ),
        child: ProposalAdjustmentPage(request: request),
      ),
    ),
  );
  return asked ?? false;
}

Future<bool> showProposalDecline(
  BuildContext context,
  Proposal proposal,
) async {
  final hasChanged = await showVanepSheet<bool>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider<ProposalDeclineCubit>(
      create: (_) => getIt<ProposalDeclineCubit>(param1: proposal.token),
      child: const ProposalDeclineSheet(),
    ),
  );
  return hasChanged ?? false;
}

Future<void> openProposalAccepted(
  BuildContext context,
  ClientServiceRequest request,
  Proposal proposal,
) {
  return Navigator.of(context).pushReplacement(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/proposals/accepted'),
      builder: (pageContext) {
        final contractToken = proposal.contractToken;
        if (contractToken == null) {
          return ProposalAcceptedPage(
            request: request,
            proposal: proposal,
            onOpenContract: (token) => replaceWithContract(pageContext, token),
          );
        }
        // The page follows the contract with the same automatic reads as its
        // detail, so the document step moves on once the PDF is ready (D17).
        return BlocProvider<ContractDetailCubit>(
          create: (_) => getIt<ContractDetailCubit>(
            param1: contractToken,
            param2: canRequestContractSignatureLink(context),
          )..load(),
          child: ContractDocumentLifecycle(
            child: BlocBuilder<ContractDetailCubit, ContractDetailState>(
              builder: (context, state) => ProposalAcceptedPage(
                request: request,
                proposal: proposal,
                documentStep: acceptedDocumentStepOf(state),
                documentReadyAt: state.contract?.document?.generatedAt,
                signatureHoursLeft: clientSignatureHoursLeftOf(
                  AppLocalizations.of(context)!,
                  state.contract,
                  DateTime.now(),
                ),
                onOpenContract: (token) => replaceWithContract(context, token),
              ),
            ),
          ),
        );
      },
    ),
  );
}

// The acceptance is a step of the way, not a place to come back to: the
// contract takes its place, and going back leads to where the family started.
// The route is built from the navigator, which outlives the page it replaces.
Future<void> replaceWithContract(BuildContext context, String contractToken) {
  final navigator = Navigator.of(context);
  return navigator.pushReplacement(
    contractDetailRoute(navigator.context, contractToken),
  );
}

// A contract that could not be read is shown as late: the family is told when
// the PDF is ready.
AcceptedDocumentStep acceptedDocumentStepOf(ContractDetailState state) {
  return switch (state.status) {
    ContractDetailStatus.initial ||
    ContractDetailStatus.loading => AcceptedDocumentStep.generating,
    ContractDetailStatus.failed ||
    ContractDetailStatus.unavailable => AcceptedDocumentStep.slow,
    ContractDetailStatus.ready => switch (contractDocumentViewOf(
      state.contract?.document,
      isSlow: state.isDocumentSlow,
    )) {
      ContractDocumentView.none ||
      ContractDocumentView.ready => AcceptedDocumentStep.ready,
      ContractDocumentView.generating => AcceptedDocumentStep.generating,
      ContractDocumentView.slow => AcceptedDocumentStep.slow,
      ContractDocumentView.unavailable => AcceptedDocumentStep.unavailable,
    },
  };
}

Future<void> openClientContracts(BuildContext context) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/client/contracts'),
      builder: (_) => BlocProvider<ContractsOverviewCubit>(
        create: (_) => getIt<ContractsOverviewCubit>()..load(),
        child: withAutoRefresh(
          onRefresh: (context) =>
              context.read<ContractsOverviewCubit>().load(isSilent: true),
          child: ClientContractsPage(
            onOpenContract: (token) => openContract(context, token),
            onOpenGroup: (group) => openContractGroup(
              context,
              group,
              viewer: ContractViewer.client,
            ),
            onSeeProposals: () => openClientProposals(context),
          ),
        ),
      ),
    ),
  );
}

Future<void> openContractGroup(
  BuildContext context,
  ContractListGroup group, {
  required ContractViewer viewer,
}) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/contracts/group'),
      builder: (_) => BlocProvider<ContractGroupCubit>(
        create: (_) => getIt<ContractGroupCubit>(param1: group)..load(),
        child: withAutoRefresh(
          onRefresh: (context) =>
              context.read<ContractGroupCubit>().load(isSilent: true),
          child: ContractGroupPage(
            group: group,
            viewer: viewer,
            onOpenContract: (token) =>
                openContract(context, token, viewer: viewer),
          ),
        ),
      ),
    ),
  );
}

Future<void> openContract(
  BuildContext context,
  String contractToken, {
  ContractViewer viewer = ContractViewer.client,
}) {
  return Navigator.of(context)
      .push(contractDetailRoute(context, contractToken, viewer: viewer));
}

Future<void> openDriverContract(BuildContext context, String contractToken) {
  return openContract(context, contractToken, viewer: ContractViewer.driver);
}

Route<void> contractDetailRoute(
  BuildContext context,
  String contractToken, {
  ContractViewer viewer = ContractViewer.client,
}) {
  final canRequestLink = canRequestContractSignatureLink(context);
  return rolePageRoute<void>(
    context: context,
    settings: const RouteSettings(name: '/contracts/detail'),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<ContractDetailCubit>(
          create: (_) => getIt<ContractDetailCubit>(
            param1: contractToken,
            param2: canRequestLink,
          )..load(),
        ),
        BlocProvider<ContractSigningCubit>(
          create: (_) => getIt<ContractSigningCubit>(
            param1: contractToken,
            param2: canRequestLink,
          ),
        ),
      ],
      child: withAutoRefresh(
        onRefresh: (context) => context
            .read<ContractDetailCubit>()
            .readContract(showRefreshing: false),
        child: Builder(
          builder: (pageContext) => ContractDetailPage(
            viewer: viewer,
            onExit: (action, contract, summary) => runContractAction(
              pageContext,
              action,
              contract: contract,
              summary: summary,
              viewer: viewer,
            ),
            onRefuse: (contract) =>
                openContractRefusal(pageContext, contract, viewer: viewer),
            buildOtherProposals: buildStudentProposals,
          ),
        ),
      ),
    ),
  );
}

Widget buildStudentProposals(Contract contract) {
  return BlocProvider<StudentProposalsCubit>(
    create: (_) => getIt<StudentProposalsCubit>(
      param1: {for (final item in contract.items) item.dependentToken},
    )..load(),
    child: withAutoRefresh(
      onRefresh: (context) => context.read<StudentProposalsCubit>().load(),
      child: Builder(
        builder: (context) => StudentProposalsSection(
          onOpen: (request) => openProposalDetail(context, request),
        ),
      ),
    ),
  );
}

Future<void> runContractAction(
  BuildContext context,
  ContractAction action, {
  required Contract contract,
  required ContractSummary? summary,
  required ContractViewer viewer,
}) async {
  final l10n = AppLocalizations.of(context)!;
  switch (action) {
    case ContractAction.review when summary != null:
      await openContractReview(
        context,
        contract: contract,
        summary: summary,
        viewer: viewer,
      );
    case ContractAction.openClauses when summary != null:
      await openContractClauses(context, summary);
    case ContractAction.openPdf:
      await openContractPdf(context, contract);
    case ContractAction.seeContract:
      await openContractReadOnly(context, viewer: viewer);
    case ContractAction.openPersonalData:
      await openPersonalDataPage(context, const PersonalDataPage());
    case ContractAction.talk:
      await openContractChat(context, contract, viewer: viewer);
    case ContractAction.call:
      final phone = callablePhoneOf(contract.clientPhone);
      if (phone == null) return;
      await callPhoneOrShowNumber(
        context,
        phone,
        title: l10n.contractClientPhoneTitle,
      );
    case ContractAction.seeOtherParty:
      await openDriverProfile(context, contract.driverToken);
    case ContractAction.seeVanStudents:
      await openContractVanStudents(context, contract);
    case ContractAction.searchDriver:
      await openDriverSearch(context);
    case ContractAction.requestQuote:
      await openQuoteRequest(context, contract.driverToken);
    // Where a contract push leads: the client's Vans tab and the driver's
    // Propostas tab, from any screen.
    case ContractAction.seeVan ||
        ContractAction.seeVans ||
        ContractAction.seeNegotiations:
      context.read<PushNavigationCubit>().openTarget(
        const ContractPushTarget(),
      );
    case ContractAction.seeTodayRoute:
      context.read<PushNavigationCubit>().openTarget(const HomePushTarget());
    case ContractAction.talkToSupport ||
        ContractAction.requestChange ||
        ContractAction.seeInstallments ||
        ContractAction.cancel:
      await openComingSoonPage(
        context,
        title: contractActionLabel(l10n, action),
        message: l10n.comingSoon,
      );
    // The page itself signs, refreshes and refuses.
    case ContractAction.review ||
        ContractAction.openClauses ||
        ContractAction.reopenSigning ||
        ContractAction.refresh ||
        ContractAction.refuse:
      return;
  }
}

Future<void> openContractReadOnly(
  BuildContext context, {
  required ContractViewer viewer,
}) {
  final detail = context.read<ContractDetailCubit>();
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/contracts/read-only'),
      builder: (_) => BlocProvider<ContractDetailCubit>.value(
        value: detail,
        child: Builder(
          builder: (pageContext) => ContractReadOnlyPage(
            viewer: viewer,
            onExit: (action, contract, summary) => runContractAction(
              pageContext,
              action,
              contract: contract,
              summary: summary,
              viewer: viewer,
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> openVanepSupport(BuildContext context, {required String title}) {
  return openComingSoonPage(
    context,
    title: title,
    message: AppLocalizations.of(context)!.comingSoon,
  );
}

// No drag to close: a drag would close the sheet while the refusal is on its
// way, and its answer would be lost.
Future<ContractRefusalOutcome?> openContractRefusal(
  BuildContext context,
  Contract contract, {
  required ContractViewer viewer,
}) {
  return showVanepSheet<ContractRefusalOutcome>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider<ContractRefusalCubit>(
      create: (_) => getIt<ContractRefusalCubit>(param1: contract.token),
      child: ContractRefusalSheet(viewer: viewer),
    ),
  );
}

Future<void> openContractClauses(
  BuildContext context,
  ContractSummary summary,
) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/contracts/clauses'),
      builder: (_) => ContractClausesPage(summary: summary),
    ),
  );
}

// With both signatures the PDF is the signed one, read from its own address
// and kept by its own version (D10).
Future<void> openContractPdf(BuildContext context, Contract contract) async {
  final signedVersion = contract.signature?.signedPdfSha256;
  final version = signedVersion ?? contract.document?.readyVersion;
  if (version == null) return;
  final exit = await Navigator.of(context).push(
    rolePageRoute<ContractDocumentExit>(
      context: context,
      settings: const RouteSettings(name: '/contracts/pdf'),
      builder: (_) => BlocProvider<ContractDocumentCubit>(
        create: (_) => getIt<ContractDocumentCubit>(
          instanceName: signedVersion == null
              ? null
              : signedContractDocumentName,
          param1: contract.token,
          param2: version,
        )..load(),
        child: ContractPdfPage(
          actions: ContractPdfActions(
            onShare: shareContractPdf,
            onSave: (pdf) =>
                getIt<FileSaver>().save(pdf.path, fileName: pdf.fileName),
          ),
        ),
      ),
    ),
  );
  if (context.mounted) refreshContractAfter(context, exit);
}

// A PDF page closes by itself when the back says the PDF is not finished;
// the detail then reads the contract again and shows its notice.
void refreshContractAfter(BuildContext context, ContractDocumentExit? exit) {
  if (exit == ContractDocumentExit.notReady) {
    context.read<ContractDetailCubit>().refresh();
  }
}

Future<bool> shareContractPdf(ContractPdf pdf) async {
  try {
    await getIt<FileSharer>().sharePdf(pdf.path, fileName: pdf.fileName);
    return true;
  } on Exception {
    return false;
  }
}

// The review shares the detail's cubits: the signature it shows and the
// answer of the link belong to the detail, which the review closes onto (D3).
Future<void> openContractReview(
  BuildContext context, {
  required Contract contract,
  required ContractSummary summary,
  required ContractViewer viewer,
}) async {
  final version = contract.document?.readyVersion;
  if (version == null) return;
  final detail = context.read<ContractDetailCubit>();
  final signing = context.read<ContractSigningCubit>();
  final exit = await Navigator.of(context).push(
    rolePageRoute<Object>(
      context: context,
      settings: const RouteSettings(name: '/contracts/review'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<ContractDetailCubit>.value(value: detail),
          BlocProvider<ContractSigningCubit>.value(value: signing),
          BlocProvider<ContractDocumentCubit>(
            create: (_) => getIt<ContractDocumentCubit>(
              param1: contract.token,
              param2: version,
            )..load(),
          ),
          BlocProvider<ContractReviewCubit>(
            create: (_) => getIt<ContractReviewCubit>(),
          ),
        ],
        child: Builder(
          builder: (pageContext) => ContractReviewPage(
            viewer: viewer,
            actions: ContractReviewActions(
              onOpenClauses: () => openContractClauses(pageContext, summary),
            ),
          ),
        ),
      ),
    ),
  );
  if (exit is ContractDocumentExit && context.mounted) {
    refreshContractAfter(context, exit);
  }
}

final Expando<bool> contractRouteOpening = Expando<bool>();

Future<void> runSingleContractRoute(
  BuildContext context,
  Future<void> Function() open,
) async {
  final navigator = Navigator.of(context);
  if (contractRouteOpening[navigator] == true) return;
  contractRouteOpening[navigator] = true;
  try {
    await open();
  } finally {
    contractRouteOpening[navigator] = false;
  }
}

// The chat of the two parties is the one of the negotiation; without it, the
// screen says so (D13).
Future<void> openContractChat(
  BuildContext context,
  Contract contract, {
  required ContractViewer viewer,
}) {
  return runSingleContractRoute(context, () async {
    final result = await getIt<ListMyConversations>()();
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final conversations = result.valueOrNull;
    if (conversations == null) {
      VanepFeedback.showError(context, l10n.conversationFailureNetwork);
      return;
    }
    final isClient = viewer == ContractViewer.client;
    final found = conversations
        .where(
          (item) => isClient
              ? item.driverToken == contract.driverToken
              : item.clientToken == contract.clientToken,
        )
        .firstOrNull;
    if (found == null) {
      VanepFeedback.showError(
        context,
        isClient
            ? l10n.contractDriverChatNotFound
            : l10n.contractClientChatNotFound,
      );
      return;
    }
    await openInboxConversation(
      context,
      found,
      viewerSide: isClient
          ? ConversationParticipant.client
          : ConversationParticipant.driver,
    );
  });
}

// The van of the contract, or the list of vans when it is not found (D13).
Future<void> openContractVanStudents(BuildContext context, Contract contract) {
  return runSingleContractRoute(context, () async {
    final vans = (await getIt<ListMyVans>()()).valueOrNull;
    if (!context.mounted) return;
    final van = vans
        ?.where((item) => item.token == contract.vehicleToken)
        .firstOrNull;
    if (van == null) {
      await openDriverVans(context);
      return;
    }
    await openDriverVanStudents(context, van);
  });
}

/// [onEditProfile] is given when the driver looks at their own profile: the
/// footer edits it instead of asking for a quote.
Future<void> openDriverProfile(
  BuildContext context,
  String driverToken, {
  Future<void> Function()? onEditProfile,
}) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/client/driver-profile'),
      builder: (_) => BlocProvider<DriverProfileCubit>(
        create: (_) =>
            getIt<DriverProfileCubit>(param1: driverToken)..loadProfile(),
        child: DriverProfilePage(
          onQuoteRequested: onEditProfile == null
              ? (driverToken) => openQuoteRequest(context, driverToken)
              : null,
          onEditRequested: onEditProfile,
        ),
      ),
    ),
  );
}

Future<void> openInboxConversation(
  BuildContext context,
  Conversation conversation, {
  required ConversationParticipant viewerSide,
}) {
  return openConversationChat(
    context,
    conversationToken: conversation.token,
    counterpartName: conversationCounterpartName(conversation, viewerSide),
    viewerSide: viewerSide,
    driverToken: conversation.driverToken,
  );
}

Route<void> conversationChatRoute(
  BuildContext context, {
  required String conversationToken,
  required String counterpartName,
  required ConversationParticipant viewerSide,
  String? driverToken,
}) {
  final l10n = AppLocalizations.of(context);
  return rolePageRoute<void>(
    context: context,
    settings: RouteSettings(name: '/${viewerSide.name}/chat'),
    builder: (_) => switch (viewerSide) {
      ConversationParticipant.client => MultiBlocProvider(
        providers: [
          BlocProvider<ChatCubit>(
            create: (_) => getIt<ChatCubit>(param1: conversationToken)..start(),
          ),
          BlocProvider<NegotiationTimelineCubit<ClientServiceRequest>>(
            create: (_) =>
                getIt<NegotiationTimelineCubit<ClientServiceRequest>>(
                  param1: conversationToken,
                )..load(),
          ),
        ],
        child: withAutoRefresh(
          onRefresh: (context) => context
              .read<NegotiationTimelineCubit<ClientServiceRequest>>()
              .load(),
          child: ChatPage<ClientServiceRequest>(
            counterpartName: counterpartName,
            viewerSide: ConversationParticipant.client,
            counterpartRoleCaption: l10n?.chatCounterpartDriverCaption,
            onViewDriverProfile: driverToken != null && driverToken.isNotEmpty
                ? () => openDriverProfile(context, driverToken)
                : null,
            negotiationActions: clientNegotiationChatActions(context),
          ),
        ),
      ),
      ConversationParticipant.driver => MultiBlocProvider(
        providers: [
          BlocProvider<ChatCubit>(
            create: (_) => getIt<ChatCubit>(param1: conversationToken)..start(),
          ),
          BlocProvider<NegotiationTimelineCubit<DriverServiceRequest>>(
            create: (_) =>
                getIt<NegotiationTimelineCubit<DriverServiceRequest>>(
                  param1: conversationToken,
                )..load(),
          ),
        ],
        child: withAutoRefresh(
          onRefresh: (context) => context
              .read<NegotiationTimelineCubit<DriverServiceRequest>>()
              .load(),
          child: ChatPage<DriverServiceRequest>(
            counterpartName: counterpartName,
            viewerSide: ConversationParticipant.driver,
            negotiationActions: driverNegotiationChatActions(context),
          ),
        ),
      ),
    },
  );
}

Future<void> openConversationChat(
  BuildContext context, {
  required String conversationToken,
  required String counterpartName,
  required ConversationParticipant viewerSide,
  String? driverToken,
}) {
  return Navigator.of(context).push(
    conversationChatRoute(
      context,
      conversationToken: conversationToken,
      counterpartName: counterpartName,
      viewerSide: viewerSide,
      driverToken: driverToken,
    ),
  );
}

/// A chat opened by an App Link has no counterpart name (only the push sends
/// it): the name then comes from the user's conversations.
Future<void> openPushChatTarget(
  BuildContext context,
  ChatPushTarget target, {
  required ConversationParticipant viewerSide,
  required bool Function() isReplaced,
}) async {
  final conversation = target.counterpartName.isEmpty
      ? await findMyConversation(
          getIt<ListMyConversations>(),
          target.conversationToken,
        )
      : null;
  if (!context.mounted || isReplaced()) return;
  await openConversationChat(
    context,
    conversationToken: target.conversationToken,
    counterpartName: conversation == null
        ? target.counterpartName
        : conversationCounterpartName(conversation, viewerSide),
    viewerSide: viewerSide,
    driverToken: conversation?.driverToken,
  );
}

Future<Conversation?> findMyConversation(
  ListMyConversations listMyConversations,
  String conversationToken,
) async {
  final result = await listMyConversations();
  return result.fold(
    (_) => null,
    (conversations) => conversations
        .where((conversation) => conversation.token == conversationToken)
        .firstOrNull,
  );
}

NegotiationChatActions<ClientServiceRequest> clientNegotiationChatActions(
  BuildContext context,
) {
  return NegotiationChatActions(
    onSeeProposal: (request) => openProposalDetail(context, request),
    onAccept: (request, proposal) =>
        openProposalAcceptance(context, request, proposal),
    onAskAdjustment: (request, proposal) async {
      await openProposalAdjustment(context, request, proposal);
    },
  );
}

Route<void> clientNegotiationChatRoute(
  BuildContext context,
  ClientServiceRequest request,
) {
  return conversationChatRoute(
    context,
    conversationToken: request.conversationToken!,
    counterpartName: request.driverName,
    viewerSide: ConversationParticipant.client,
    driverToken: request.driverToken,
  );
}

Future<void> openClientNegotiationChat(
  BuildContext context,
  ClientServiceRequest request,
) async {
  if (request.conversationToken == null) return;
  await Navigator.of(context)
      .push(clientNegotiationChatRoute(context, request));
}

DriverRequirementActions driverRequirementActions(BuildContext context) {
  return DriverRequirementActions(
    onRegisterVan: () => openDriverVanRegistration(context),
    onOpenPersonalAddress: () => openPersonalAddressForm(context),
    onOpenDocuments: () => openDriverDocuments(context),
    onOpenPersonalDocuments: () => openDriverPersonalDocuments(context),
    onOpenVanDocuments: (van) => openDriverVanDocuments(context, van: van),
  );
}

DriverNegotiationActions driverNegotiationActions(BuildContext context) {
  return DriverNegotiationActions(
    onChat: (request) => openDriverNegotiationChat(context, request),
    onDecline: (request) => showRequestDecline(context, request),
    onComposeProposal: (arguments) => openProposalComposer(context, arguments),
    onKeep: (request, proposal, keepLabel) =>
        showKeepProposal(context, request, proposal, keepLabel: keepLabel),
    onOpenContract: (contractToken) =>
        openDriverContract(context, contractToken),
    onOpenNegotiation: (requestToken) =>
        openDriverNegotiation(context, requestToken),
    onOpenNegotiations: () => openDriverNegotiations(context),
    requirements: driverRequirementActions(context),
  );
}

void openDriverNegotiations(BuildContext context) {
  context.read<PushNavigationCubit>().openTarget(const ProposalPushTarget());
}

// No drag to close: it would close the sheet while the keep is on its way.
Future<Proposal?> showKeepProposal(
  BuildContext context,
  DriverServiceRequest request,
  Proposal proposal, {
  required String keepLabel,
}) {
  return showVanepSheet<Proposal>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider<KeepProposalCubit>(
      create: (_) => getIt<KeepProposalCubit>(
        param1: proposal.token,
        param2: request.conversationToken,
      ),
      child: KeepProposalSheet(proposal: proposal, keepLabel: keepLabel),
    ),
  );
}

Future<void> openDriverNegotiation(BuildContext context, String requestToken) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/negotiation'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<DriverNegotiationCubit>(
            create: (_) =>
                getIt<DriverNegotiationCubit>(param1: requestToken)..load(),
          ),
          BlocProvider<OtherNegotiationsCubit>(
            create: (_) =>
                getIt<OtherNegotiationsCubit>(param1: requestToken)..load(),
          ),
        ],
        child: withAutoRefresh(
          onRefresh: (context) =>
              context.read<DriverNegotiationCubit>().refresh(),
          child: DriverNegotiationPage(
            actions: driverNegotiationActions(context),
          ),
        ),
      ),
    ),
  );
}

// No drag to close: it would close the sheet while the answer is on its way.
Future<RequestDeclineOutcome?> showRequestDecline(
  BuildContext context,
  DriverServiceRequest request,
) {
  return showVanepSheet<RequestDeclineOutcome>(
    context: context,
    enableDrag: false,
    builder: (_) => BlocProvider<RequestDeclineCubit>(
      create: (_) => getIt<RequestDeclineCubit>(param1: request.token),
      child: RequestDeclineSheet(request: request),
    ),
  );
}

Future<ProposalComposerOutcome?> openProposalComposer(
  BuildContext context,
  ProposalComposerArguments arguments,
) {
  return Navigator.of(context).push<ProposalComposerOutcome>(
    rolePageRoute<ProposalComposerOutcome>(
      context: context,
      settings: const RouteSettings(name: '/driver/proposals/compose'),
      builder: (_) => BlocProvider<ProposalComposerCubit>(
        create: (_) => getIt<ProposalComposerCubit>(param1: arguments)..load(),
        child: ProposalComposerPage(
          requirements: driverRequirementActions(context),
          onOpenNegotiations: () => openDriverNegotiations(context),
        ),
      ),
    ),
  );
}

NegotiationChatActions<DriverServiceRequest> driverNegotiationChatActions(
  BuildContext context,
) {
  return NegotiationChatActions(
    onSeeProposal: (request) => openDriverNegotiation(context, request.token),
    onKeep: (request, proposal) => showKeepProposal(
      context,
      request,
      proposal,
      keepLabel: adjustmentWordingOf(context, request, proposal).keep,
    ),
    onNewVersion: (request, proposal) => openProposalComposer(
      context,
      ProposalComposerArguments(
        requestToken: request.token,
        previousProposalToken: proposal.token,
        firstStep: adjustmentWordingOf(context, request, proposal).firstStep,
      ),
    ),
  );
}

AdjustmentWording adjustmentWordingOf(
  BuildContext context,
  DriverServiceRequest request,
  Proposal proposal,
) {
  return AdjustmentWording.of(
    AppLocalizations.of(context)!,
    findPendingChanges(
      DriverNegotiationDetail(request: request, versions: [proposal]),
    ),
  );
}

Future<void> openDriverNegotiationChat(
  BuildContext context,
  DriverServiceRequest request,
) async {
  final conversationToken = request.conversationToken;
  if (conversationToken == null) return;
  await openConversationChat(
    context,
    conversationToken: conversationToken,
    counterpartName: request.clientFirstName,
    viewerSide: ConversationParticipant.driver,
  );
}

Future<void> openDriverVans(BuildContext context) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/vans'),
      builder: (_) => BlocProvider<DriverVansCubit>(
        create: (_) => getIt<DriverVansCubit>()..loadVans(),
        child: const DriverVansPage(),
      ),
    ),
  );
}

Widget provideDriverCompliance(
  DriverComplianceCubit? compliance,
  Widget child,
) {
  if (compliance != null) {
    return BlocProvider<DriverComplianceCubit>.value(
      value: compliance,
      child: child,
    );
  }
  return BlocProvider<DriverComplianceCubit>(
    create: (_) => getIt<DriverComplianceCubit>()..load(),
    child: child,
  );
}

Future<void> openDriverProfessionalData(BuildContext context) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/professional-data'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<ProfessionalDataCubit>(
            create: (_) => getIt<ProfessionalDataCubit>()..load(),
          ),
          BlocProvider<DriverComplianceCubit>(
            create: (_) => getIt<DriverComplianceCubit>()..load(),
          ),
        ],
        child: Builder(
          builder: (pageContext) {
            final compliance = pageContext.read<DriverComplianceCubit>();
            return ProfessionalDataPage(
              actions: ProfessionalDataActions(
                onOpenServiceAreas: () => openDriverServiceAreas(pageContext),
                onOpenPersonalDocuments: () => openDriverPersonalDocuments(
                  pageContext,
                  compliance: compliance,
                ),
                onOpenVanDocuments: () =>
                    openDriverVanDocuments(pageContext, compliance: compliance),
                onOpenEdit: (driverToken) =>
                    openDriverProfessionalDataEdit(pageContext, driverToken),
                onOpenPublicProfile: (driverToken) => openDriverProfile(
                  pageContext,
                  driverToken,
                  onEditProfile: () =>
                      openDriverProfessionalDataEdit(pageContext, driverToken),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

Future<void> openDriverProfessionalDataEdit(
  BuildContext context,
  String driverToken,
) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/professional-data/edit'),
      builder: (_) => BlocProvider<ProfessionalDataEditCubit>(
        create: (_) =>
            getIt<ProfessionalDataEditCubit>(param1: driverToken)..load(),
        child: const ProfessionalDataEditPage(),
      ),
    ),
  );
}

Future<void> openDriverDocuments(BuildContext context) async {
  final compliance = getIt<DriverComplianceCubit>()..load();
  try {
    final group = await showDriverDocumentsSheet(
      context,
      compliance: compliance,
    );
    if (!context.mounted) return;
    switch (group) {
      case DriverDocumentsGroup.personal:
        await openDriverPersonalDocuments(context, compliance: compliance);
      case DriverDocumentsGroup.vans:
        await openDriverVanDocuments(context, compliance: compliance);
      case null:
        return;
    }
  } finally {
    await compliance.close();
  }
}

Future<void> openDriverPersonalDocuments(
  BuildContext context, {
  DriverComplianceCubit? compliance,
}) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/documents/personal'),
      builder: (_) => provideDriverCompliance(
        compliance,
        Builder(
          builder: (pageContext) => PersonalDocumentsPage(
            onOpenDocument: (entry) =>
                openDriverDocumentDetail(pageContext, entry),
          ),
        ),
      ),
    ),
  );
}

Future<void> openDriverVanDocuments(
  BuildContext context, {
  DriverVan? van,
  DriverComplianceCubit? compliance,
}) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/documents/vans'),
      builder: (_) => provideDriverCompliance(
        compliance,
        Builder(
          builder: (pageContext) => VehicleDocumentsPage(
            onlyVehicleToken: van?.token,
            onOpenDocument: (entry, vehicle) => openDriverDocumentDetail(
              pageContext,
              entry,
              vehicleToken: vehicle.token,
            ),
            onRegisterVan: () async {
              await openDriverVanRegistration(pageContext);
              if (!pageContext.mounted) return;
              await pageContext.read<DriverComplianceCubit>().refresh();
            },
          ),
        ),
      ),
    ),
  );
}

Future<void> openDriverDocumentDetail(
  BuildContext context,
  DocumentEntry entry, {
  String? vehicleToken,
}) {
  return Navigator.of(context).push(
    driverDocumentDetailRoute(
      context,
      context.read<DriverComplianceCubit>(),
      entry,
      vehicleToken: vehicleToken,
    ),
  );
}

Route<void> driverDocumentDetailRoute(
  BuildContext context,
  DriverComplianceCubit compliance,
  DocumentEntry entry, {
  String? vehicleToken,
}) {
  final type = entry.requirement.type;
  return rolePageRoute<void>(
    context: context,
    settings: const RouteSettings(name: '/driver/documents/detail'),
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<DriverComplianceCubit>.value(value: compliance),
        BlocProvider<DocumentFileCubit>(
          create: (_) => getIt<DocumentFileCubit>(),
        ),
      ],
      child: Builder(
        builder: (pageContext) => DocumentDetailPage(
          type: type,
          vehicleToken: vehicleToken,
          onSend: () => openDocumentSubmission(
            pageContext,
            type: type,
            vehicleToken: vehicleToken,
          ),
          onOpenImage: (imageUrl) =>
              openDocumentImage(pageContext, type, imageUrl),
          onOpenPdf: (path) => openDocumentPdf(pageContext, type, path),
        ),
      ),
    ),
  );
}

Future<void> openDocumentSubmission(
  BuildContext context, {
  required DocumentType type,
  String? vehicleToken,
}) async {
  final compliance = context.read<DriverComplianceCubit>();
  final l10n = AppLocalizations.of(context)!;
  final loaded = compliance.state.compliance;
  final vehicle = vehicleToken == null || loaded == null
      ? null
      : findVehicle(loaded, vehicleToken);
  final vehicleCaption = vehicle == null
      ? null
      : l10n.vanStudentsCaption(vehicle.model, vehicle.plate);
  final cubit = getIt<DocumentSubmissionCubit>(
    param1: type,
    param2: vehicleToken,
  );
  final picked = await showDocumentSourceSheet(context, cubit);
  if (!picked || !context.mounted) {
    await cubit.close();
    return;
  }
  await Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/documents/submission'),
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider<DriverComplianceCubit>.value(value: compliance),
          BlocProvider<DocumentSubmissionCubit>.value(value: cubit),
        ],
        child: Builder(
          builder: (pageContext) => DocumentSubmissionFlowPage(
            vehicleCaption: vehicleCaption,
            onOpenPdf: (path) => openDocumentPdf(pageContext, type, path),
            onBackToDocuments: () =>
                Navigator.of(pageContext).popUntil(isOutsideDocumentFlow),
            onOpenPending: (entry, pendingVehicleToken) => unawaited(
              replaceDocumentFlowWithDetail(
                pageContext,
                compliance,
                entry,
                vehicleToken: pendingVehicleToken,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await cubit.close();
}

const driverDocumentFlowRoutes = {
  '/driver/documents/detail',
  '/driver/documents/submission',
};

bool isOutsideDocumentFlow(Route<dynamic> route) =>
    !driverDocumentFlowRoutes.contains(route.settings.name);

Future<void> replaceDocumentFlowWithDetail(
  BuildContext context,
  DriverComplianceCubit compliance,
  DocumentEntry entry, {
  String? vehicleToken,
}) {
  final navigator = Navigator.of(context);
  return navigator.pushAndRemoveUntil(
    driverDocumentDetailRoute(
      navigator.context,
      compliance,
      entry,
      vehicleToken: vehicleToken,
    ),
    isOutsideDocumentFlow,
  );
}

Future<void> openDocumentPdf(
  BuildContext context,
  DocumentType type,
  String path,
) {
  return openPdfViewer(
    context,
    path: path,
    title: documentTypeLabel(AppLocalizations.of(context)!, type),
  );
}

Future<void> openPdfViewer(
  BuildContext context, {
  required String path,
  required String title,
  String? caption,
}) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/pdf'),
      builder: (_) =>
          VanepPdfViewerPage(path: path, title: title, caption: caption),
    ),
  );
}

Future<void> openDocumentImage(
  BuildContext context,
  DocumentType type,
  String imageUrl,
) {
  final l10n = AppLocalizations.of(context)!;
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/documents/file'),
      builder: (_) => DocumentImagePage(
        title: documentTypeLabel(l10n, type),
        images: [
          ApiImageProvider(path: imageUrl, loader: getIt<ApiImageLoader>()),
        ],
      ),
    ),
  );
}

Future<void> openDriverVanRegistration(BuildContext context) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/vans/register'),
      builder: (_) => BlocProvider<DriverVansCubit>(
        create: (_) => getIt<DriverVansCubit>()..loadVans(),
        child: const DriverVanRegistrationPage(),
      ),
    ),
  );
}

String vanCaptionOf(AppLocalizations l10n, DriverVan van) {
  return l10n.vanStudentsCaption(van.model, van.plate);
}

Future<void> openDriverVanStudents(BuildContext context, DriverVan van) {
  final l10n = AppLocalizations.of(context)!;
  final vanCaption = vanCaptionOf(l10n, van);
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/vans/students'),
      builder: (pageContext) => BlocProvider<VanStudentsCubit>(
        create: (_) => getIt<VanStudentsCubit>(param1: van.token)..load(),
        child: VanStudentsPage(
          vanCaption: vanCaption,
          sharer: getIt<TextSharer>(),
          onAddStudent: () =>
              openUnlinkedPassengerForm(pageContext, van.token, vanCaption),
          onOpenStudent: (student) =>
              openDriverVanStudentDetail(pageContext, student, vanCaption),
        ),
      ),
    ),
  );
}

Future<void> openDriverVanStudentDetail(
  BuildContext context,
  DriverStudent student,
  String vanCaption,
) {
  return Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/vans/students/detail'),
      builder: (_) => BlocProvider<VanStudentDetailCubit>(
        create: (_) => getIt<VanStudentDetailCubit>(param1: student)..load(),
        child: VanStudentDetailPage(vanCaption: vanCaption),
      ),
    ),
  );
}

Future<String?> openUnlinkedPassengerForm(
  BuildContext context,
  String vehicleToken,
  String vanCaption,
) {
  return Navigator.of(context).push<String>(
    rolePageRoute<String>(
      context: context,
      settings: const RouteSettings(name: '/driver/vans/students/add'),
      builder: (_) => BlocProvider<UnlinkedPassengerFormCubit>(
        create: (_) => getIt<UnlinkedPassengerFormCubit>(param1: vehicleToken),
        child: UnlinkedPassengerFormPage(vanCaption: vanCaption),
      ),
    ),
  );
}

Future<void> openDriverServiceAreas(BuildContext context) async {
  final autocomplete = getIt<PlaceAutocompleteController>();
  await Navigator.of(context).push(
    rolePageRoute<void>(
      context: context,
      settings: const RouteSettings(name: '/driver/service-areas'),
      builder: (_) => BlocProvider<DriverServiceAreasCubit>(
        create: (_) => getIt<DriverServiceAreasCubit>()..loadMyAreas(),
        child: DriverServiceAreasPage(autocomplete: autocomplete),
      ),
    ),
  );
  autocomplete.dispose();
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const VanepBrandSplash();
  }
}

bool canRequestContractSignatureLink(BuildContext context) {
  final state = context.read<AuthCubit>().state;
  if (state is! AuthAuthenticated) return false;
  final type = state.session.profile.type;
  return type == UserType.client || type == UserType.driver;
}

MaterialPageRoute<T> rolePageRoute<T>({
  required BuildContext context,
  required RouteSettings settings,
  required WidgetBuilder builder,
}) {
  return MaterialPageRoute<T>(
    settings: settings,
    builder: (pageContext) {
      final state = context.read<AuthCubit>().state;
      if (state is AuthAuthenticated &&
          state.session.profile.type == UserType.assistant &&
          AssistantRouteGuard.isRestricted(settings.name)) {
        return const SizedBox.shrink();
      }
      return builder(pageContext);
    },
  );
}
