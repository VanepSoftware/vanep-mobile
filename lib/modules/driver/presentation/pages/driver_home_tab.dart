import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/core/ui/vanep_greeting_header.dart';
import 'package:vanep_mobile/core/ui/vanep_home_top_bar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver/domain/entities/driver_home_data.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_cubit.dart';
import 'package:vanep_mobile/modules/driver/presentation/cubit/driver_home_state.dart';
import 'package:vanep_mobile/modules/driver/presentation/driver_home_localizations.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_companion_sections.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_main_card.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_onboarding_cards.dart';
import 'package:vanep_mobile/modules/driver/presentation/widgets/driver_home_shortcuts.dart';

class DriverHomeTab extends StatefulWidget {
  const DriverHomeTab({
    required this.displayName,
    required this.onMenuTapped,
    required this.onNotificationsTapped,
    this.navigation,
    super.key,
  });

  final String displayName;
  final VoidCallback onMenuTapped;
  final VoidCallback onNotificationsTapped;
  final DriverHomeNavigation? navigation;

  @override
  State<DriverHomeTab> createState() => DriverHomeTabState();
}

class DriverHomeTabState extends State<DriverHomeTab> {
  @override
  void initState() {
    super.initState();
    context.read<DriverHomeCubit>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverHomeCubit>();
    final navigation =
        widget.navigation ?? PendingDriverHomeNavigation(context);
    return SafeArea(
      bottom: false,
      child: BlocConsumer<DriverHomeCubit, DriverHomeState>(
        listenWhen: (previous, current) =>
            current.confirmedStop != null &&
            current.confirmedStop != previous.confirmedStop,
        listener: (context, state) =>
            showStopConfirmedMessage(context, state.confirmedStop!),
        builder: (context, state) {
          final data = state.data;
          final resolved = data == null ? null : cubit.rules.resolve(data);
          return RefreshIndicator(
            onRefresh: cubit.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                VanepHomeTopBar(
                  onMenuTapped: widget.onMenuTapped,
                  onNotificationsTapped: widget.onNotificationsTapped,
                ),
                const SizedBox(height: 8),
                DriverHomeGreetingSection(
                  displayName: widget.displayName,
                  shiftStartTime: state.shiftStartTime,
                  phase: resolved?.phase,
                  shift: data?.todayTrip?.label,
                ),
                const SizedBox(height: 14),
                if (state.loading || state.busy)
                  const LinearProgressIndicator(),
                if (state.error case final DriverHomeMessage error)
                  DriverHomeNoticeBanner(
                    state.errorDetail ?? error.localize(l10n),
                    onRetry: state.errorDetail == null ? cubit.refresh : null,
                  ),
                if (resolved?.blockBanner case final DriverHomeMessage banner)
                  DriverHomeNoticeBanner(banner.localize(l10n)),
                if (data != null && resolved != null) ...[
                  if (data.outsideWorkingHours)
                    DriverHomeNoticeBanner(l10n.driverHomeOutsideHours),
                  DriverHomeMainCard(
                    data: data,
                    phase: resolved.phase,
                    navigation: navigation,
                    enabled: !state.busy && !state.loading,
                    sharingLocation: state.sharingLocation,
                    onLocationSharingChanged: cubit.setLocationSharing,
                    onStartRoute: cubit.startRoute,
                    onConfirmStop: cubit.confirmBySlide,
                    onSubmitRegistration: cubit.submitRegistration,
                  ),
                  DriverHomeCompanionSections(
                    phase: resolved.phase,
                    data: data,
                    rules: cubit.rules,
                    navigation: navigation,
                  ),
                  const SizedBox(height: 20),
                  DriverHomeShortcuts(
                    data: data,
                    rules: cubit.rules,
                    onOpen: navigation.openShortcut,
                  ),
                  if (resolved.phase == HomePhase.inProgress)
                    DriverEndRouteFooter(
                      onEndRoute: () => navigation.openShortcut(Shortcut.route),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

void showStopConfirmedMessage(
  BuildContext context,
  StopConfirmation confirmation,
) {
  final l10n = AppLocalizations.of(context)!;
  final name = confirmation.studentName;
  final message = confirmation.action == StopAction.boarding
      ? l10n.driverHomeBoardingConfirmed(name)
      : l10n.driverHomeDisembarkingConfirmed(name);
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: context.palette.success),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
}

class DriverHomeGreetingSection extends StatelessWidget {
  const DriverHomeGreetingSection({
    required this.displayName,
    required this.shiftStartTime,
    required this.phase,
    this.shift,
    this.today,
    super.key,
  });

  final String displayName;
  final String shiftStartTime;
  final HomePhase? phase;

  /// Shift of today's trip as returned by the API (e.g. `MORNING`).
  final String? shift;

  /// Date shown in the subtitle; defaults to the device clock.
  final DateTime? today;

  String extractFirstName() {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return '';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (shiftStartTime.isNotEmpty || phase == null) {
      return VanepGreetingHeader(
        displayName: displayName,
        subtitle: shiftStartTime.isEmpty
            ? null
            : l10n.driverShiftStartsAt(shiftStartTime),
      );
    }
    final firstName = extractFirstName();
    final date = toBeginningOfSentenceCase(
      DateFormat.MMMMEEEEd(l10n.localeName).format(today ?? DateTime.now()),
    );
    final (title, subtitle, showVerifiedIcon) = switch (phase!) {
      HomePhase.incomplete => (
        l10n.driverHomeGreetingHello(firstName),
        l10n.driverHomeSubtitleIncomplete,
        false,
      ),
      HomePhase.underReview => (
        l10n.driverHomeGreetingHello(firstName),
        l10n.driverHomeSubtitleUnderReview,
        false,
      ),
      HomePhase.rejected => (
        l10n.driverHomeGreetingHello(firstName),
        l10n.driverHomeSubtitleRejected,
        false,
      ),
      HomePhase.buildingRoute => (
        l10n.driverHomeGreetingHello(firstName),
        l10n.driverHomeSubtitleBuildingRoute,
        true,
      ),
      HomePhase.beforeDeparture => (
        l10n.driverHomeGreetingHello(firstName),
        date,
        false,
      ),
      HomePhase.inProgress => (
        l10n.driverHomeInProgress,
        shift == null ? date : localizeDriverShift(l10n, shift!),
        false,
      ),
      HomePhase.shiftCompleted => (
        l10n.driverHomeCompleted,
        l10n.driverHomeSubtitleShiftCompletedOn(date, firstName),
        false,
      ),
      HomePhase.noRouteToday => (
        l10n.driverHomeGreetingHello(firstName),
        date,
        false,
      ),
      HomePhase.blocked => (
        l10n.driverHomeGreetingHelloPlain(firstName),
        date,
        false,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: context.palette.textPrimary,
            letterSpacing: -0.4,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            if (showVerifiedIcon) ...[
              Icon(Icons.verified, size: 16, color: context.palette.success),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class DriverHomeNoticeBanner extends StatelessWidget {
  const DriverHomeNoticeBanner(this.text, {this.onRetry, super.key});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      liveRegion: true,
      child: Material(
        color: context.palette.warningSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: context.palette.warningBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: context.typography.body.copyWith(
                  color: context.palette.warningInk,
                ),
              ),
              if (onRetry != null)
                TextButton(
                  onPressed: onRetry,
                  child: Text(AppLocalizations.of(context)!.driverHomeRetry),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

// TODO(VAN-66): Replace pending navigation as destination screens become available;
// DriverShell injects the real one for documents and the registration steps.
class PendingDriverHomeNavigation implements DriverHomeNavigation {
  const PendingDriverHomeNavigation(this.context);

  final BuildContext context;

  void openPage(String title) => openComingSoonPage(
    context,
    title: title,
    message: AppLocalizations.of(context)!.comingSoon,
  );

  @override
  void openShortcut(Shortcut shortcut) => openPage(switch (shortcut) {
    Shortcut.students => AppLocalizations.of(context)!.driverHomeStudents,
    Shortcut.route => AppLocalizations.of(context)!.driverHomeRoute,
    Shortcut.absences => AppLocalizations.of(context)!.driverHomeAbsences,
    Shortcut.financial => AppLocalizations.of(context)!.driverHomeFinancial,
    Shortcut.assistants => AppLocalizations.of(context)!.driverHomeAssistants,
    Shortcut.documents => AppLocalizations.of(
      context,
    )!.driverHomeDocumentsShortcut,
  });

  @override
  void openRegularization() =>
      openPage(AppLocalizations.of(context)!.driverHomeRegularization);

  @override
  void openRegistrationStep(
    RegistrationStep step,
    RegistrationProgress progress,
  ) => step == RegistrationStep.documents
      ? openShortcut(Shortcut.documents)
      : openPage(registrationStepTitle(AppLocalizations.of(context)!, step));

  @override
  void openChecklist(String tripId) =>
      openPage(AppLocalizations.of(context)!.driverHomeChecklist);

  @override
  void callContact(String tripId) =>
      openPage(AppLocalizations.of(context)!.driverHomeContact);
}
