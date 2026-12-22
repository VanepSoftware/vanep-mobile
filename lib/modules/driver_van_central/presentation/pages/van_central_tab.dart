import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_cubit.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/cubit/van_central_state.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/pages/van_assistants_page.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_central_menus.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_register_prompt.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_selected_card.dart';
import 'package:vanep_mobile/modules/driver_van_central/presentation/widgets/van_switch_sheet.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';

class VanCentralTab extends StatelessWidget {
  const VanCentralTab({
    required this.onRegisterVan,
    required this.onOpenVanDetails,
    required this.onOpenServiceAreas,
    required this.onOpenStudents,
    required this.onOpenVanDocuments,
    required this.onOpenComingSoon,
    super.key,
  });

  final Future<void> Function() onRegisterVan;
  final Future<void> Function() onOpenVanDetails;
  final Future<void> Function() onOpenServiceAreas;
  final Future<void> Function(DriverVan van) onOpenStudents;
  final Future<void> Function(DriverVan van) onOpenVanDocuments;
  final Future<void> Function(String title) onOpenComingSoon;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VanCentralCubit>();

    Future<void> openThenRefresh(Future<void> Function() open) async {
      await open();
      await cubit.refresh();
    }

    final actions = VanCentralActions(
      onRegisterVan: () => openThenRefresh(onRegisterVan),
      onOpenVanDetails: () => openThenRefresh(onOpenVanDetails),
      onOpenServiceAreas: () => openThenRefresh(onOpenServiceAreas),
      onOpenStudents: () {
        final van = cubit.state.selectedVan;
        if (van != null) openThenRefresh(() => onOpenStudents(van));
      },
      onOpenVanDocuments: () {
        final van = cubit.state.selectedVan;
        if (van != null) openThenRefresh(() => onOpenVanDocuments(van));
      },
      onOpenAssistants: () => openThenRefresh(() => openVanAssistants(context)),
      onAcceptingStudentsChanged: cubit.setAcceptingStudents,
      onOpenComingSoon: onOpenComingSoon,
    );

    return BlocConsumer<VanCentralCubit, VanCentralState>(
      listenWhen: (previous, current) =>
          current.attendanceChangeFailed && !previous.attendanceChangeFailed,
      listener: (context, _) => VanepFeedback.showError(
        context,
        AppLocalizations.of(context)!.vanCentralAttendanceError,
      ),
      builder: (context, state) {
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: context.palette.action,
            onRefresh: cubit.refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                VanCentralHeader(
                  showAddVan: state.hasVans,
                  onAddVan: actions.onRegisterVan,
                ),
                const SizedBox(height: 18),
                VanCentralBody(state: state, actions: actions),
              ],
            ),
          ),
        );
      },
    );
  }
}

class VanCentralHeader extends StatelessWidget {
  const VanCentralHeader({
    required this.showAddVan,
    required this.onAddVan,
    super.key,
  });

  final bool showAddVan;
  final VoidCallback onAddVan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        Expanded(
          child: Text(l10n.navVans, style: context.typography.pageTitle),
        ),
        if (showAddVan)
          IconButton.outlined(
            tooltip: l10n.vanCentralAddVan,
            onPressed: onAddVan,
            style: IconButton.styleFrom(
              backgroundColor: context.palette.card,
              side: BorderSide(color: context.palette.inputBorder),
            ),
            icon: Icon(Icons.add, color: context.palette.textPrimary),
          ),
      ],
    );
  }
}

class VanCentralBody extends StatelessWidget {
  const VanCentralBody({required this.state, required this.actions, super.key});

  final VanCentralState state;
  final VanCentralActions actions;

  Future<void> switchVan(BuildContext context) async {
    final cubit = context.read<VanCentralCubit>();
    final choice = await showVanSwitchSheet(
      context,
      vans: state.vans,
      selectedVanToken: state.selectedVan?.token,
    );
    switch (choice) {
      case VanChosen(:final vanToken):
        cubit.selectVan(vanToken);
      case NewVanRequested():
        actions.onRegisterVan();
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedVan = state.selectedVan;

    return switch (state.status) {
      VanCentralStatus.loading => Padding(
        padding: EdgeInsets.only(top: 48),
        child: Center(
          child: CircularProgressIndicator(color: context.palette.action),
        ),
      ),
      VanCentralStatus.loadFailed => VanepErrorView(
        message: l10n.vanCentralLoadError,
        retryLabel: l10n.driversRetryButton,
        onRetry: context.read<VanCentralCubit>().load,
      ),
      VanCentralStatus.loaded when selectedVan == null => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.vanCentralNoVanSubtitle, style: context.typography.body),
          const SizedBox(height: 22),
          VanRegisterPrompt(onRegisterVan: actions.onRegisterVan),
          const SizedBox(height: 22),
          VanCentralNoVanMenus(actions: actions),
        ],
      ),
      VanCentralStatus.loaded => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VanSelectedCard(
            van: selectedVan!,
            occupancy: state.selectedVanOccupancy,
            onSwitchVan: state.vans.length > 1
                ? () => switchVan(context)
                : null,
          ),
          const SizedBox(height: 24),
          VanCentralMenus(state: state, actions: actions),
        ],
      ),
    };
  }
}
