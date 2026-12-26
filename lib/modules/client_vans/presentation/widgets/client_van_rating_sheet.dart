import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_home/domain/value_objects/driver_rating_availability.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/driver_rating_state.dart';

const driverRatingStars = 5;

Future<void> showDriverRatingSheet(
  BuildContext context,
  ClientVanDriver driver,
) async {
  final sent = await showVanepSheet<bool>(
    context: context,
    builder: (_) => BlocProvider<DriverRatingCubit>(
      create: (_) => getIt<DriverRatingCubit>(param1: driver.token)..load(),
      child: DriverRatingSheet(driverName: firstNameOf(driver.name)),
    ),
  );
  if (sent != true || !context.mounted) return;
  VanepFeedback.showInfo(
    context,
    AppLocalizations.of(context)!.clientHomeRateSent,
  );
}

class DriverRatingSheet extends StatelessWidget {
  const DriverRatingSheet({required this.driverName, super.key});

  final String driverName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(title: l10n.clientVansRateDriverTitle(driverName)),
            const SizedBox(height: 8),
            BlocConsumer<DriverRatingCubit, DriverRatingState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status &&
                  current.status == DriverRatingStatus.sent,
              listener: (context, _) => Navigator.of(context).pop(true),
              builder: (context, state) => switch (state.status) {
                DriverRatingStatus.loading => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: context.palette.action,
                    ),
                  ),
                ),
                DriverRatingStatus.loadFailed => VanepErrorView(
                  message: l10n.clientVanRatingLoadError,
                  retryLabel: l10n.clientVansRetry,
                  onRetry: context.read<DriverRatingCubit>().load,
                ),
                _ => switch (state.availability) {
                  DriverRatingAvailability.alreadyRated => DriverRatingNotice(
                    text: l10n.clientVanRatingAlreadySent(driverName),
                  ),
                  DriverRatingAvailability.tooEarly => DriverRatingNotice(
                    text: l10n.clientVanRatingTooEarly,
                  ),
                  _ => DriverRatingForm(state: state),
                },
              },
            ),
          ],
        ),
      ),
    );
  }
}

class DriverRatingNotice extends StatelessWidget {
  const DriverRatingNotice({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      child: Text(
        text,
        style: context.typography.body.copyWith(
          height: 1.45,
          color: context.palette.textSecondary,
        ),
      ),
    );
  }
}

class DriverRatingForm extends StatelessWidget {
  const DriverRatingForm({required this.state, super.key});

  final DriverRatingState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverRatingCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var stars = 1; stars <= driverRatingStars; stars++)
              IconButton(
                tooltip: l10n.clientHomeRateStars(stars),
                isSelected: stars <= state.stars,
                onPressed: state.isSending
                    ? null
                    : () => cubit.pickStars(stars),
                iconSize: 40,
                color: context.palette.textMuted,
                icon: const Icon(Icons.star_border_rounded),
                selectedIcon: const Icon(
                  Icons.star_rounded,
                  color: VanepColors.ratingStar,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          l10n.clientVanRatingNote,
          textAlign: TextAlign.center,
          style: context.typography.cardSubtitle,
        ),
        if (state.status == DriverRatingStatus.sendFailed) ...[
          const SizedBox(height: 12),
          Text(
            l10n.clientHomeRateFailed,
            textAlign: TextAlign.center,
            style: context.typography.cardSubtitle.copyWith(
              color: context.palette.dangerText,
            ),
          ),
        ],
        const SizedBox(height: 20),
        VanepPrimaryButton(
          label: l10n.clientHomeRateConfirmSend,
          isLoading: state.isSending,
          onPressed: state.stars == 0 ? null : cubit.send,
        ),
      ],
    );
  }
}
