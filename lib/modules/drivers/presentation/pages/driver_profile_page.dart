import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_cubit.dart';
import 'package:vanep_mobile/modules/drivers/presentation/cubit/driver_profile_state.dart';
import 'package:vanep_mobile/modules/drivers/presentation/formatters/driver_profile_formatters.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_profile_sections.dart';

class DriverProfilePage extends StatelessWidget {
  const DriverProfilePage({
    this.onQuoteRequested,
    this.onEditRequested,
    super.key,
  });

  final ValueChanged<String>? onQuoteRequested;

  /// Set when the driver previews their own profile.
  final Future<void> Function()? onEditRequested;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocBuilder<DriverProfileCubit, DriverProfileState>(
      builder: (context, state) {
        final profile = state.profile;
        final failure = state.failure;

        return Scaffold(
          backgroundColor: context.palette.card,
          appBar: profile != null
              ? null
              : VanepAppBar(title: l10n.findVanProfileButton),
          bottomNavigationBar: switch ((profile, onEditRequested)) {
            (null, _) => null,
            (_, final onEdit?) => _DriverProfileEditBar(
              onPressed: () async {
                await onEdit();
                if (context.mounted) {
                  await context.read<DriverProfileCubit>().loadProfile();
                }
              },
            ),
            (final profile?, null) => _DriverProfileBottomBar(
              available: profile.available,
              onPressed: profile.available && onQuoteRequested != null
                  ? () => onQuoteRequested!(profile.token)
                  : null,
            ),
          },
          body: switch ((profile, failure)) {
            (final profile?, _) => _DriverProfileBody(profile: profile),
            (null, final failure?) => VanepErrorView(
              message: driverProfileFailureLabel(l10n, failure),
              retryLabel: l10n.driversRetryButton,
              onRetry: context.read<DriverProfileCubit>().loadProfile,
            ),
            (null, null) => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }
}

class _DriverProfileBody extends StatelessWidget {
  const _DriverProfileBody({required this.profile});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final bio = profile.bio?.trim();
    final sections = <Widget>[
      if (bio != null && bio.isNotEmpty) DriverProfileBioSection(bio: bio),
      DriverProfileVacanciesSection(profile: profile),
      DriverProfileServiceSection(profile: profile),
      DriverProfileVansSection(profile: profile),
      DriverProfileRatingsSection(profile: profile),
      if (profile.verified) DriverProfileVerifiedCard(profile: profile),
    ];

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            DriverProfileCoverCarousel(profile: profile),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DriverProfileIdentityBlock(profile: profile),
                  for (final section in sections) ...[
                    const SizedBox(height: 28),
                    section,
                  ],
                ],
              ),
            ),
          ],
        ),
        Positioned(
          top: 8,
          left: 16,
          child: SafeArea(
            bottom: false,
            child: Material(
              color: context.palette.card,
              shape: const CircleBorder(),
              elevation: 2,
              shadowColor: context.palette.shadow.withValues(alpha: 0.16),
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: 40,
                height: 40,
                child: BackButton(color: context.palette.textPrimary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DriverProfileBottomBar extends StatelessWidget {
  const _DriverProfileBottomBar({
    required this.available,
    required this.onPressed,
  });

  final bool available;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        border: Border(top: BorderSide(color: context.palette.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!available) ...[
              Text(
                l10n.quoteRequestDriverUnavailable,
                textAlign: TextAlign.center,
                style: context.typography.cardSubtitle,
              ),
              const SizedBox(height: 8),
            ],
            VanepPrimaryButton(
              label: l10n.driverProfileRequestQuoteButton,
              leadingIcon: Icons.request_quote_outlined,
              onPressed: onPressed,
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverProfileEditBar extends StatelessWidget {
  const _DriverProfileEditBar({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: context.palette.card,
        border: Border(top: BorderSide(color: context.palette.divider)),
      ),
      child: SafeArea(
        top: false,
        child: VanepPrimaryButton(
          label: l10n.driverProfileEditPublicButton,
          leadingIcon: Icons.edit_outlined,
          onPressed: onPressed,
        ),
      ),
    );
  }
}
