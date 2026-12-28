import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_now_builder.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_selector.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_switch_sheet.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_view.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_empty_view.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_vans_skeleton.dart';

class ClientVansPage extends StatelessWidget {
  const ClientVansPage({
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final ClientVanActions actions;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ClientVansCubit>();

    return Scaffold(
      backgroundColor: context.palette.surface,
      body: SafeArea(
        bottom: false,
        child: BlocConsumer<ClientVansCubit, ClientVansState>(
          listenWhen: (previous, current) =>
              current.status == ClientVansStatus.loaded &&
              current.failure != null &&
              previous.failure == null,
          listener: (context, _) => VanepFeedback.showError(
            context,
            AppLocalizations.of(context)!.clientVansLoadError,
          ),
          builder: (context, state) => RefreshIndicator(
            color: context.palette.action,
            onRefresh: cubit.loadVans,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: buildContent(context, state),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> buildContent(BuildContext context, ClientVansState state) {
    final l10n = AppLocalizations.of(context)!;
    final selectedVan = state.selectedVan;
    return switch (state.status) {
      ClientVansStatus.loading => const [ClientVansSkeleton()],
      ClientVansStatus.loadFailed => [
        const ClientVansTitle(),
        const SizedBox(height: 18),
        VanepErrorView(
          message: l10n.clientVansLoadError,
          retryLabel: l10n.clientVansRetry,
          onRetry: context.read<ClientVansCubit>().loadVans,
        ),
      ],
      ClientVansStatus.loaded when selectedVan == null => [
        const ClientVansTitle(),
        ClientVansEmptyView(onSearchVans: actions.onSearchVans),
      ],
      ClientVansStatus.loaded => [
        VanepNowBuilder(
          clock: clock,
          builder: (context, now) => SelectedClientVan(
            vans: state.vans,
            van: selectedVan!,
            now: now,
            actions: actions,
          ),
        ),
      ],
    };
  }
}

class ClientVansTitle extends StatelessWidget {
  const ClientVansTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context)!.navVans,
      style: context.typography.pageTitle.copyWith(letterSpacing: -0.5),
    );
  }
}

class SelectedClientVan extends StatelessWidget {
  const SelectedClientVan({
    required this.vans,
    required this.van,
    required this.now,
    required this.actions,
    super.key,
  });

  final List<ClientVan> vans;
  final ClientVan van;
  final DateTime now;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClientVanSelector(
          van: van,
          anotherVanNeedsYou: vans.any(
            (other) =>
                other.token != van.token &&
                needsFamilyAction(clientVanStageOf(other, now)),
          ),
          onTap: () => switchVan(context),
        ),
        const SizedBox(height: clientVanSectionGap),
        ClientVanView(
          key: ValueKey(van.token),
          van: van,
          now: now,
          actions: actions,
        ),
      ],
    );
  }

  Future<void> switchVan(BuildContext context) async {
    final cubit = context.read<ClientVansCubit>();
    final choice = await showClientVanSwitchSheet(
      context,
      vans: vans,
      selectedVanToken: van.token,
      now: now,
    );
    switch (choice) {
      case ClientVanChosen(:final vanToken):
        cubit.selectVan(vanToken);
      case AnotherVanRequested():
        actions.onSearchVans();
      case null:
        return;
    }
  }
}
