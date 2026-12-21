import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/service_area_summary.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_search/domain/entities/driver_search_result.dart';

const _shownServiceAreas = 2;

class FindVanDriverCard extends StatelessWidget {
  const FindVanDriverCard({
    required this.driver,
    this.onTap,
    this.onProfileTapped,
    this.onQuoteRequested,
    super.key,
  });

  final DriverSearchResult driver;
  final VoidCallback? onTap;
  final VoidCallback? onProfileTapped;
  final VoidCallback? onQuoteRequested;

  @override
  Widget build(BuildContext context) {
    final openProfile = onProfileTapped ?? onTap;

    return VanepCard(
      onTap: openProfile,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Identity(driver: driver),
                _Highlights(driver: driver),
              ],
            ),
          ),
          Divider(height: 1, color: context.palette.divider),
          _Actions(
            onProfileTapped: openProfile,
            onQuoteRequested: onQuoteRequested,
          ),
        ],
      ),
    );
  }
}

class _Identity extends StatelessWidget {
  const _Identity({required this.driver});

  final DriverSearchResult driver;

  @override
  Widget build(BuildContext context) {
    final tone = vanepInitialAvatarColors(context.palette, driver.token);

    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            VanepAvatar(
              photoUrl: driver.photoUrl,
              size: 56,
              initials: initialsOf(driver.name),
              backgroundColor: tone.surface,
              foregroundColor: tone.text,
            ),
            Positioned(
              right: -4,
              bottom: -4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified,
                  size: 20,
                  color: context.palette.action,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                driver.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.typography.cardTitle.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              _RatingLine(driver: driver),
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          height: 56,
          child: Align(
            alignment: Alignment.topCenter,
            child: _AvailabilityIcon(available: driver.available),
          ),
        ),
      ],
    );
  }
}

class _RatingLine extends StatelessWidget {
  const _RatingLine({required this.driver});

  final DriverSearchResult driver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rating = driver.rating;
    if (rating == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            size: 16,
            color: context.palette.action,
          ),
          const SizedBox(width: 4),
          Text(
            l10n.findVanNewOnVanep,
            style: context.typography.cardSubtitle.copyWith(
              color: context.palette.action,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      );
    }

    final formatted = NumberFormat('0.0', l10n.localeName).format(rating);
    final count = driver.ratingCount;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Icon(Icons.star_rounded, size: 16, color: context.palette.warning),
        Text(formatted, style: context.typography.ratingLabel),
        if (count != null && count > 0)
          Text('($count)', style: context.typography.cardSubtitle),
      ],
    );
  }
}

class _AvailabilityIcon extends StatelessWidget {
  const _AvailabilityIcon({required this.available});

  final bool available;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Icon(
      available ? Icons.event_seat_rounded : Icons.event_busy_rounded,
      size: 20,
      color: available ? context.palette.success : context.palette.danger,
      semanticLabel: available
          ? l10n.findVanSpotsAvailable
          : l10n.findVanSpotsFull,
    );
  }
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.driver});

  final DriverSearchResult driver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final areas = summarizeServiceAreas(
      l10n,
      driver.serviceAreas,
      maxShown: _shownServiceAreas,
    ).text;
    final years = driver.experienceYears;
    final rows = <Widget>[
      if (areas.isNotEmpty)
        _HighlightRow(icon: Icons.place_outlined, text: areas),
      if (years != null && years > 0)
        _HighlightRow(
          icon: Icons.workspace_premium_outlined,
          text: l10n.findVanExperienceYearsShort(years),
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                row,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightRow extends StatelessWidget {
  const _HighlightRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: context.palette.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: context.palette.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.onProfileTapped,
    required this.onQuoteRequested,
  });

  final VoidCallback? onProfileTapped;
  final VoidCallback? onQuoteRequested;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final quoteEnabled = onQuoteRequested != null;

    return SizedBox(
      height: 52,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ActionCell(
              icon: Icons.person_outline_rounded,
              label: l10n.findVanProfileButton,
              foreground: context.palette.textPrimary,
              onTap: onProfileTapped,
            ),
          ),
          VerticalDivider(width: 1, color: context.palette.divider),
          Expanded(
            child: _ActionCell(
              icon: Icons.request_quote_outlined,
              label: l10n.findVanRequestQuoteButton,
              foreground: quoteEnabled
                  ? context.palette.onAction
                  : context.palette.disabledText,
              background: quoteEnabled
                  ? context.palette.action
                  : context.palette.disabledSurface,
              emphasized: true,
              onTap: onQuoteRequested,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCell extends StatelessWidget {
  const _ActionCell({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.onTap,
    this.background,
    this.emphasized = false,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color? background;
  final bool emphasized;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background ?? Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: foreground),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
                  color: foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
