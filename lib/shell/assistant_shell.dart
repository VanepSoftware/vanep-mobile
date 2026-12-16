import 'package:vanep_mobile/core/formatters/school_shift_label.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_home_top_bar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_students_cubit.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_students_state.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_van_selector_cubit.dart';
import 'package:vanep_mobile/modules/assistant/presentation/cubit/assistant_van_selector_state.dart';
import 'package:vanep_mobile/modules/assistant/presentation/pages/assistant_home_tab.dart';
import 'package:vanep_mobile/modules/assistant/presentation/pages/assistant_students_page.dart';
import 'package:vanep_mobile/modules/assistant/presentation/pages/assistant_vans_page.dart';
import 'package:vanep_mobile/modules/assistant/presentation/widgets/assistant_van_selector_sheet.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/user_profile.dart';
import 'package:vanep_mobile/modules/push_notifications/domain/value_objects/push_navigation_target.dart';
import 'package:vanep_mobile/modules/push_notifications/presentation/widgets/push_navigation_listener.dart';
import 'package:vanep_mobile/shell/assistant_bottom_nav.dart';
import 'package:vanep_mobile/shell/shell_account_drawer.dart';

const assistantHomeTabIndex = 0;

const assistantStudentsTabIndex = 2;

class AssistantShell extends StatefulWidget {
  const AssistantShell({required this.profile, super.key});

  final UserProfile profile;

  @override
  State<AssistantShell> createState() => AssistantShellState();
}

class AssistantShellState extends State<AssistantShell> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  int selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return PushNavigationListener(
      openTarget: openPushTarget,
      child: buildScaffold(context),
    );
  }

  Widget buildScaffold(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: context.palette.surface,
      drawer: ShellAccountDrawer(profile: widget.profile),
      onDrawerChanged: (isOpened) => refreshAccountWhenDrawerOpens(
        context,
        widget.profile,
        isOpened: isOpened,
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                children: [
                  VanepHomeTopBar(
                    onMenuTapped: () => scaffoldKey.currentState?.openDrawer(),
                    onNotificationsTapped: () => openNotifications(context),
                  ),
                  const SizedBox(height: 12),
                  // The students list has its own van chips. Offstage keeps
                  // the listener below alive while that tab is open.
                  Offstage(
                    offstage: selectedIndex == assistantStudentsTabIndex,
                    child:
                        BlocBuilder<
                          AssistantVanSelectorCubit,
                          AssistantVanSelectorState
                        >(
                          builder: (context, state) {
                            if (state.isLoading) {
                              return VanepCard(
                                child: SizedBox(
                                  height: 48,
                                  child: Center(
                                    child: SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: context.palette.action,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }

                            if (state.failure != null) {
                              return VanepErrorView(
                                message: l10n.assistantVansLoadError,
                                retryLabel: l10n.assistantVansRetry,
                                onRetry: context
                                    .read<AssistantVanSelectorCubit>()
                                    .loadVans,
                              );
                            }

                            if (state.vans.isEmpty) {
                              return VanepCard(
                                onTap: () => openAssistantVansPage(
                                  context,
                                  widget.profile,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      color: context.palette.textSecondary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        l10n.assistantNoVansLinked,
                                        style: context.typography.cardSubtitle,
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: context.palette.textSecondary,
                                    ),
                                  ],
                                ),
                              );
                            }

                            if (state.hasActiveVan) {
                              final van = state.selectedVan!;
                              final vanTitle = van.model.isNotEmpty
                                  ? '${van.model} • ${van.plate}'
                                  : van.plate;
                              final shiftLabel = formatApiSchoolShift(
                                l10n,
                                van.shift,
                              );
                              final subtitle = shiftLabel.isNotEmpty
                                  ? '${l10n.assistantSelectedVan} • $shiftLabel'
                                  : l10n.assistantSelectedVan;

                              return VanepCard(
                                onTap: state.hasMultipleVans
                                    ? () => openVanSelector(context, state)
                                    : null,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: context.palette.actionSurface,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.airport_shuttle_rounded,
                                        color: context.palette.action,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            vanTitle,
                                            style: context.typography.cardTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle,
                                            style:
                                                context.typography.cardSubtitle,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (state.hasMultipleVans)
                                      TextButton(
                                        onPressed: () =>
                                            openVanSelector(context, state),
                                        child: Text(
                                          l10n.assistantSwitchVan,
                                          style: context.typography.linkAction,
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }

                            return const SizedBox.shrink();
                          },
                        ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: selectedIndex,
                children: [
                  AssistantHomeTab.withCubit(
                    displayName: widget.profile.name ?? '',
                    email: widget.profile.email,
                    vanSelector: context.read<AssistantVanSelectorCubit>(),
                  ),
                  AssistantVansPage.withCubit(),
                  // Built only while open: its loading shimmer would keep
                  // animating behind the other tabs.
                  if (selectedIndex == assistantStudentsTabIndex)
                    BlocBuilder<AssistantStudentsCubit, AssistantStudentsState>(
                      builder: (context, state) =>
                          AssistantStudentsBody(state: state),
                    )
                  else
                    const SizedBox.shrink(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: AssistantBottomNav(
        currentIndex: selectedIndex,
        onDestinationSelected: selectShellTab,
      ),
    );
  }

  /// The assistant has no screen per link yet: every link or push (the
  /// assistant invite included, which the home already shows) opens the home.
  /// Consuming it here also keeps it from firing later in another account.
  Future<void> openPushTarget(
    BuildContext context,
    PushNavigationTarget target,
  ) async {
    Navigator.of(context).popUntil((route) => route.isFirst);
    selectShellTab(assistantHomeTabIndex);
  }

  void selectShellTab(int index) {
    if (index == assistantStudentsTabIndex &&
        selectedIndex != assistantStudentsTabIndex) {
      context.read<AssistantStudentsCubit>().loadStudents();
    }
    setState(() => selectedIndex = index);
  }
}

Future<void> openVanSelector(
  BuildContext context,
  AssistantVanSelectorState state,
) {
  final cubit = context.read<AssistantVanSelectorCubit>();
  return showAssistantVanSelectorSheet(
    context,
    vans: state.vans,
    selectedVan: state.selectedVan,
    onSelectVan: cubit.selectVan,
  );
}
