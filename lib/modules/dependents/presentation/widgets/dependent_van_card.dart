import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_contract_icon.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/van_contract.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_detail_page.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_status.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';

class DependentVanCard extends StatelessWidget {
  const DependentVanCard({
    required this.dependent,
    required this.vanActions,
    super.key,
  });

  final Dependent dependent;
  final ClientVanActions? vanActions;

  @override
  Widget build(BuildContext context) {
    final vansCubit = findClientVansCubit(context);
    if (vansCubit == null) {
      return VanepMenuCard(items: [unknownVanItem(context)]);
    }

    return BlocBuilder<ClientVansCubit, ClientVansState>(
      bloc: vansCubit,
      builder: (context, state) {
        final van = findVanForDependent(state.vans, dependent);
        return VanepMenuCard(
          items: [
            if (van != null) ...[
              linkedVanItem(context, van, vansCubit),
              contractItem(context, van.contract!),
            ] else if (state.status == ClientVansStatus.loaded)
              withoutVanItem(context)
            else
              unknownVanItem(
                context,
                onTap: () => reloadVans(context, vansCubit),
              ),
          ],
        );
      },
    );
  }

  VanepMenuItem linkedVanItem(
    BuildContext context,
    ClientVan van,
    ClientVansCubit vansCubit,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final actions = vanActions;

    return VanepMenuItem(
      label: l10n.dependentRowVan,
      icon: Icons.airport_shuttle_outlined,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle,
            size: 20,
            color: context.palette.success,
            semanticLabel: l10n.dependentHasVan,
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: context.palette.textMuted),
        ],
      ),
      onTap: actions == null
          ? null
          : () => openClientVanDetail(
              context,
              vansCubit: vansCubit,
              vanToken: van.token,
              actions: actions,
            ),
    );
  }

  VanepMenuItem contractItem(BuildContext context, Contract contract) {
    final l10n = AppLocalizations.of(context)!;

    return VanepMenuItem(
      label: l10n.dependentRowContract,
      leading: VanepMenuIconCircle(
        child: VanepContractIcon(color: context.palette.textSecondary),
      ),
      subtitle: contract.status == ContractStatus.active
          ? l10n.dependentContractActiveUntil(
              formatNumericDate(l10n, contract.endsOn),
            )
          : null,
      onTap: () => vanActions?.onOpenContract(contract.token),
    );
  }

  VanepMenuItem withoutVanItem(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return VanepMenuItem(
      label: l10n.dependentRowVan,
      icon: Icons.airport_shuttle_outlined,
      subtitle: l10n.dependentWithoutVan,
      trailing: const SizedBox.shrink(),
    );
  }

  VanepMenuItem unknownVanItem(BuildContext context, {VoidCallback? onTap}) {
    return VanepMenuItem(
      label: AppLocalizations.of(context)!.dependentRowVan,
      icon: Icons.airport_shuttle_outlined,
      onTap: onTap,
    );
  }
}

ClientVansCubit? findClientVansCubit(BuildContext context) {
  final provided = context.read<ClientVansCubit?>();
  if (provided != null) return provided;
  return getIt.isRegistered<ClientVansCubit>()
      ? getIt<ClientVansCubit>()
      : null;
}

ClientVan? findVanForDependent(List<ClientVan> vans, Dependent dependent) {
  for (final van in vans) {
    final contract = van.contract;
    if (contract == null || !isContractInProgress(contract)) continue;
    if (van.passengers.any((item) => item.dependentToken == dependent.token)) {
      return van;
    }
  }
  return null;
}

Future<void> reloadVans(BuildContext context, ClientVansCubit vansCubit) async {
  await vansCubit.loadVans();
  if (!context.mounted || vansCubit.state.failure == null) return;
  VanepFeedback.showError(
    context,
    AppLocalizations.of(context)!.clientVansLoadError,
  );
}
