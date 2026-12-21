import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/drivers_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_card.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class DriversHomeBody extends StatelessWidget {
  const DriversHomeBody({this.onDriverSelected, super.key});

  final ValueChanged<String>? onDriverSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<DriversCubit, DriversState>(
      builder: (context, state) {
        return switch (state.status) {
          DriversStatus.initial ||
          DriversStatus.loading => const DriversSkeletonList(),
          DriversStatus.error => VanepErrorView(
            message: l10n.driversLoadError,
            retryLabel: l10n.driversRetryButton,
            onRetry: () => context.read<DriversCubit>().loadRecentDrivers(),
          ),
          DriversStatus.loaded => DriversSuggestionsList(
            drivers: state.visibleDrivers,
            emptyMessage: l10n.driversEmpty,
            onDriverSelected: onDriverSelected,
          ),
        };
      },
    );
  }
}

class DriversSkeletonList extends StatelessWidget {
  const DriversSkeletonList({this.count = 3, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    return VanepSkeletonList(
      count: count,
      buildPlaceholder: (context) => const DriverCardSkeleton(),
    );
  }
}

class DriversSuggestionsList extends StatelessWidget {
  const DriversSuggestionsList({
    required this.drivers,
    required this.emptyMessage,
    this.onDriverSelected,
    super.key,
  });

  final List<Driver> drivers;
  final String emptyMessage;
  final ValueChanged<String>? onDriverSelected;

  @override
  Widget build(BuildContext context) {
    if (drivers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Text(
          emptyMessage,
          textAlign: TextAlign.center,
          style: context.typography.cardSubtitle,
        ),
      );
    }

    return Column(
      children: [
        for (final driver in drivers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DriverCard(
              driver: driver,
              onTap: selectDriverCallback(onDriverSelected, driver.token),
            ),
          ),
      ],
    );
  }
}

VoidCallback? selectDriverCallback(
  ValueChanged<String>? onDriverSelected,
  String driverToken,
) {
  if (onDriverSelected == null) return null;
  return () => onDriverSelected(driverToken);
}
