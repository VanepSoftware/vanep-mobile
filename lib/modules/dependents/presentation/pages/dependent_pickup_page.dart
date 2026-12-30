import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_city_picker_sheet.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_map_placeholder.dart';
import 'package:vanep_mobile/core/ui/vanep_postal_address_form.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/domain/entities/personal_address.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/domain/failures/dependent_failure.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_pickup_cubit.dart';
import 'package:vanep_mobile/modules/dependents/presentation/cubit/dependent_pickup_state.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_contract_lock.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_editor_frame.dart';

Future<Dependent?> openDependentPickup(
  BuildContext context, {
  required Dependent dependent,
}) {
  final isLocked = findContractInProgress(context, dependent) != null;
  return Navigator.of(context).push<Dependent>(
    MaterialPageRoute<Dependent>(
      builder: (_) =>
          DependentPickupPage(dependent: dependent, isLocked: isLocked),
    ),
  );
}

class DependentPickupPage extends StatelessWidget {
  const DependentPickupPage({
    required this.dependent,
    required this.isLocked,
    super.key,
  });

  final Dependent dependent;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onLockedTap = isLocked
        ? () => showContractChangeNotice(
            context,
            text: l10n.dependentContractLocksPickup,
          )
        : null;

    return BlocProvider(
      create: (_) {
        final cubit = getIt<DependentPickupCubit>(param1: dependent);
        if (!isLocked) cubit.loadProfileAddress();
        return cubit;
      },
      child: DependentEditorFrame(
        title: l10n.dependentRowPickup,
        caption: dependentFirstName(dependent.name),
        body: DependentPickupBody(onLockedTap: onLockedTap),
        bottomBar:
            DependentEditorSaveBar<DependentPickupCubit, DependentPickupState>(
              label: l10n.dependentEditorSave,
              onLockedTap: onLockedTap,
              onSaved: (state) => Navigator.of(context).pop(state.saved),
            ),
      ),
    );
  }
}

class DependentPickupBody extends StatelessWidget {
  const DependentPickupBody({this.onLockedTap, super.key});

  final VoidCallback? onLockedTap;

  Future<void> openCityPicker(BuildContext context) async {
    final cubit = context.read<DependentPickupCubit>();
    await cubit.refreshCities(cubit.state.draft.address.uf);
    if (!context.mounted) return;
    await showVanepCityPickerSheet(
      context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const DependentPickupCityPicker(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DependentPickupCubit>();

    return BlocConsumer<DependentPickupCubit, DependentPickupState>(
      listenWhen: (previous, current) => current.failure != previous.failure,
      listener: (context, state) {
        final failure = state.failure;
        if (!shouldShowDependentFailureFeedback(failure)) return;
        VanepFeedback.showError(context, dependentFailureLabel(l10n, failure!));
      },
      builder: (context, state) {
        final cepFailure = state.cepFailure;

        return DependentLockedArea(
          onLockedTap: onLockedTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VanepMapPlaceholder(
                pinIcon: Icons.location_on,
                actionLabel: l10n.mapAdjustAction,
              ),
              const SizedBox(height: 20),
              if (state.canUseProfileAddress) ...[
                DependentUseProfileAddressCard(
                  address: state.profileAddress!,
                  onTap: cubit.useProfileAddress,
                ),
                const SizedBox(height: 16),
              ],
              VanepPostalAddressForm(
                draft: state.draft.address,
                ufOptions: [
                  for (final option in state.catalogStates) option.uf,
                ],
                showErrors: state.showsAddressErrors,
                isLookingUpCep: state.isLookingUpCep,
                enabled: !state.isSaving,
                zipErrorText: cepFailure == null
                    ? null
                    : dependentCepFailureLabel(l10n, cepFailure),
                cityErrorText: state.failure is DependentCityNotFoundFailure
                    ? l10n.dependentFailureCityNotFound
                    : null,
                onZipChanged: cubit.updateZipCode,
                onStreetChanged: cubit.updateStreet,
                onNumberChanged: cubit.updateNumber,
                onComplementChanged: cubit.updateComplement,
                onNeighborhoodChanged: cubit.updateNeighborhood,
                onUfChanged: cubit.selectUf,
                onCityTap: () => openCityPicker(context),
              ),
            ],
          ),
        );
      },
    );
  }
}

class DependentPickupCityPicker extends StatelessWidget {
  const DependentPickupCityPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DependentPickupCubit>();

    return BlocBuilder<DependentPickupCubit, DependentPickupState>(
      builder: (context, state) {
        final failure = state.catalogFailure;
        return VanepCityPickerSheet(
          options: [
            for (final city in state.catalogCities)
              VanepCityOption(token: city.token, name: city.name),
          ],
          selectedToken: state.draft.address.cityToken,
          errorText: failure == null
              ? null
              : dependentCatalogFailureLabel(l10n, failure),
          onSearchChanged: (query) =>
              cubit.refreshCities(state.draft.address.uf, search: query),
          onSelected: (option) {
            final city = state.catalogCities.firstWhere(
              (candidate) => candidate.token == option.token,
            );
            cubit.selectCity(city);
            Navigator.of(context).pop();
          },
        );
      },
    );
  }
}

class DependentUseProfileAddressCard extends StatelessWidget {
  const DependentUseProfileAddressCard({
    required this.address,
    required this.onTap,
    super.key,
  });

  final PersonalAddress address;
  final VoidCallback onTap;

  String get summary {
    final number = address.number?.trim() ?? '';
    final neighborhood = address.neighborhood?.trim() ?? '';
    final street = number.isEmpty
        ? address.street
        : '${address.street}, $number';
    final place = [
      if (neighborhood.isNotEmpty) neighborhood,
      '${address.cityName}/${address.stateUf}',
    ].join(' · ');
    return '$street\n$place';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final action = context.palette.action;

    return VanepCard(
      color: context.palette.infoSurface,
      borderColor: context.palette.actionBorder,
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
      onTap: onTap,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Icon(Icons.home, color: action),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.dependentPickupUseProfileAddress,
                    style: context.typography.cardTitle.copyWith(
                      fontSize: 15,
                      color: action,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(summary, style: context.typography.cardSubtitle),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(Icons.chevron_right, color: action),
          ],
        ),
      ),
    );
  }
}
