import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/schedule_labels.dart';
import 'package:vanep_mobile/core/domain/schedule/operation_shift.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/service_area_summary.dart';
import 'package:vanep_mobile/core/network/api_image_provider.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/drivers/presentation/formatters/driver_profile_formatters.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_ratings_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_van_photos_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_service_areas_sheet.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_verification_sheet.dart';

const _shownServiceAreas = 3;
const _shownReviews = 5;

void _openVanPhotos(BuildContext context, DriverProfile profile) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DriverVanPhotosPage(profile: profile),
    ),
  );
}

/// Seção do perfil público: título maior que o das telas de lista, como no
/// canvas, com o link opcional à direita.
class _ProfileSection extends StatelessWidget {
  const _ProfileSection({
    required this.title,
    required this.child,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final Widget child;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: context.typography.sectionTitle.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                    color: context.palette.textPrimary,
                  ),
                ),
              ),
            ),
            if (actionLabel != null && onAction != null)
              VanepLinkButton(label: actionLabel, onPressed: onAction),
          ],
        ),
        SizedBox(height: actionLabel != null && onAction != null ? 2 : 12),
        child,
      ],
    );
  }
}

class DriverProfileCoverCarousel extends StatefulWidget {
  const DriverProfileCoverCarousel({required this.profile, super.key});

  final DriverProfile profile;

  @override
  State<DriverProfileCoverCarousel> createState() =>
      _DriverProfileCoverCarouselState();
}

class _DriverProfileCoverCarouselState
    extends State<DriverProfileCoverCarousel> {
  final PageController _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photos = collectDriverVehiclePhotos(l10n, widget.profile);

    return Semantics(
      button: photos.isNotEmpty,
      label: photos.isEmpty ? null : l10n.driverProfileOpenPhotos,
      child: GestureDetector(
        onTap: photos.isEmpty
            ? null
            : () => openDriverPhotoViewer(
                context,
                photos: driverVehicleViewerItems(photos),
                initialIndex: _index,
              ),
        child: SizedBox(
          height: 246,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photos.isEmpty)
                const _NoPhotoPlaceholder(iconSize: 56)
              else
                PageView.builder(
                  controller: _controller,
                  itemCount: photos.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final entry = photos[index];
                    final image = apiImageFor(context, entry.url);
                    if (image == null) {
                      return const _NoPhotoPlaceholder(iconSize: 56);
                    }
                    return Image(
                      image: image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const _NoPhotoPlaceholder(iconSize: 56),
                    );
                  },
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 24,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.palette.card,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                ),
              ),
              if (photos.isNotEmpty)
                Positioned(
                  right: 12,
                  bottom: 36,
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: VanepColors.brandNavy.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 16,
                          color: VanepColors.onBrand,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.driverProfilePhotoCounter(
                            _index + 1,
                            photos.length,
                          ),
                          style: context.typography.ratingLabel.copyWith(
                            color: VanepColors.onBrand,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverProfileIdentityBlock extends StatelessWidget {
  const DriverProfileIdentityBlock({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tone = vanepInitialAvatarColors(context.palette, profile.token);
    final rating = profile.rating;
    final experience = profile.experienceYears;
    final count = profile.ratingCount;

    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            _ProfilePhoto(
              profile: profile,
              avatar: VanepAvatar(
                photoUrl: profile.photoUrl,
                size: 68,
                initials: initialsOf(profile.name),
                backgroundColor: tone.surface,
                foregroundColor: tone.text,
              ),
            ),
            if (profile.verified)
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
                    size: 22,
                    color: context.palette.action,
                    semanticLabel: l10n.driverProfileVerifiedBadge,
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
                profile.name,
                style: context.typography.cardTitle.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 5),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 5,
                runSpacing: 2,
                children: [
                  if (rating != null) ...[
                    Icon(
                      Icons.star_rounded,
                      size: 17,
                      color: context.palette.warning,
                    ),
                    Text(
                      formatDriverRating(l10n, rating),
                      style: context.typography.ratingLabel.copyWith(
                        fontSize: 14,
                      ),
                    ),
                    if (count != null && count > 0)
                      Text(
                        '($count)',
                        style: context.typography.cardSubtitle.copyWith(
                          fontSize: 14,
                        ),
                      ),
                  ] else
                    Text(
                      l10n.findVanNewOnVanep,
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 14,
                      ),
                    ),
                  if (experience != null && experience > 0) ...[
                    const _Dot(),
                    Text(
                      l10n.driverProfileExperience(experience),
                      style: context.typography.cardSubtitle.copyWith(
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfilePhoto extends StatelessWidget {
  const _ProfilePhoto({required this.profile, required this.avatar});

  final DriverProfile profile;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final photoUrl = profile.photoUrl;
    if (photoUrl == null || photoUrl.isEmpty) return avatar;
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      button: true,
      label: l10n.driverProfileOpenProfilePhoto,
      child: GestureDetector(
        onTap: () => openDriverPhotoViewer(
          context,
          photos: [
            DriverPhotoViewerItem(
              url: photoUrl,
              title: l10n.driverProfilePhotoTitle,
              caption: profile.name,
            ),
          ],
        ),
        child: avatar,
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 3,
      height: 3,
      decoration: BoxDecoration(
        color: context.palette.textMuted,
        shape: BoxShape.circle,
      ),
    );
  }
}

class DriverProfileBioSection extends StatelessWidget {
  const DriverProfileBioSection({required this.bio, super.key});

  final String bio;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return _ProfileSection(
      title: l10n.driverProfileAbout,
      child: Text(
        bio,
        style: context.typography.body.copyWith(
          fontSize: 15,
          height: 1.6,
          color: context.palette.textSecondary,
        ),
      ),
    );
  }
}

class DriverProfileVacanciesSection extends StatelessWidget {
  const DriverProfileVacanciesSection({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vacancies = profile.shiftVacancies;

    final tiles = vacancies.isEmpty
        ? [
            _VacancyTile(
              icon: profile.available
                  ? Icons.event_seat_rounded
                  : Icons.event_busy_rounded,
              caption: null,
              label: profile.available
                  ? l10n.findVanSpotsAvailable
                  : l10n.findVanSpotsFull,
              tone: profile.available
                  ? _VacancyTone.available
                  : _VacancyTone.full,
            ),
          ]
        : [for (final vacancy in vacancies) _tileOf(l10n, vacancy)];

    return _ProfileSection(
      title: l10n.driverProfileVacanciesSectionTitle,
      child: Column(
        children: [
          for (var i = 0; i < tiles.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: tiles[i]),
                const SizedBox(width: 10),
                Expanded(
                  child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  _VacancyTile _tileOf(AppLocalizations l10n, DriverShiftVacancy vacancy) {
    final spots = vacancy.spots;
    return _VacancyTile(
      icon: switch (vacancy.shift) {
        OperationShift.morning => Icons.wb_sunny_rounded,
        OperationShift.afternoon => Icons.wb_twilight_rounded,
        OperationShift.night => Icons.nights_stay_rounded,
      },
      caption: operationShiftLabel(l10n, vacancy.shift),
      label: spots <= 0
          ? l10n.driverProfileShiftFull
          : l10n.driverProfileShiftVacancyAvailable(spots),
      tone: spots <= 0
          ? _VacancyTone.full
          : spots == 1
          ? _VacancyTone.lastSpot
          : _VacancyTone.available,
    );
  }
}

enum _VacancyTone { available, lastSpot, full }

class _VacancyTile extends StatelessWidget {
  const _VacancyTile({
    required this.icon,
    required this.caption,
    required this.label,
    required this.tone,
  });

  final IconData icon;
  final String? caption;
  final String label;
  final _VacancyTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (background, accent, text) = switch (tone) {
      _VacancyTone.available => (
        palette.successSurface,
        palette.success,
        palette.success,
      ),
      _VacancyTone.lastSpot => (
        palette.warningSurface,
        palette.warning,
        palette.warningText,
      ),
      _VacancyTone.full => (
        palette.disabledSurface,
        palette.textMuted,
        palette.textSecondary,
      ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 26, color: accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (caption != null)
                  Text(
                    caption!,
                    style: context.typography.cardSubtitle.copyWith(
                      fontSize: 12,
                    ),
                  ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DriverProfileServiceSection extends StatelessWidget {
  const DriverProfileServiceSection({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final areas = profile.serviceAreas
        .map((area) => area.trim())
        .where((area) => area.isNotEmpty)
        .toList();
    final workStart = profile.workStartTime;
    final workEnd = profile.workEndTime;
    final workDays = profile.workDays;
    final waitMinutes = profile.waitToleranceMinutes;

    final infoRows = <Widget>[
      if (workStart != null && workEnd != null)
        _ServiceInfoRow(
          icon: Icons.schedule_outlined,
          text: formatDriverWorkHours(l10n, workStart, workEnd, workDays),
        ),
      if (waitMinutes != null)
        _ServiceInfoRow(
          icon: Icons.timer_outlined,
          text: l10n.driverProfileWaitToleranceSummary(waitMinutes),
        ),
    ];

    if (areas.isEmpty && infoRows.isEmpty) return const SizedBox.shrink();

    return _ProfileSection(
      title: l10n.driverProfileServiceSectionTitle,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.palette.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.palette.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (areas.isNotEmpty)
                _ServiceAreasRow(areas: areas, profile: profile),
              if (areas.isNotEmpty && infoRows.isNotEmpty)
                Divider(height: 1, color: context.palette.divider),
              if (infoRows.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: infoRows,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceAreasRow extends StatelessWidget {
  const _ServiceAreasRow({required this.areas, required this.profile});

  final List<String> areas;
  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final summary = summarizeServiceAreas(
      l10n,
      areas,
      maxShown: _shownServiceAreas,
    );
    final more = summary.more;
    final hasMore = more != null;

    final text = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: summary.names),
          if (more != null)
            TextSpan(
              text: ' $more',
              style: TextStyle(
                color: context.palette.action,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );

    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(Icons.location_on, size: 20, color: context.palette.action),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle.merge(
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.5,
                color: context.palette.textPrimary,
              ),
              child: text,
            ),
          ),
          if (hasMore)
            Icon(Icons.chevron_right, color: context.palette.textMuted),
        ],
      ),
    );

    if (!hasMore) return row;
    return Semantics(
      button: true,
      label: l10n.driverProfileServiceAreasSeeAll(areas.length),
      child: InkWell(
        onTap: () => DriverServiceAreasSheet.show(context, areas: areas),
        child: ExcludeSemantics(child: row),
      ),
    );
  }
}

class _ServiceInfoRow extends StatelessWidget {
  const _ServiceInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.palette.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: context.palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DriverProfileVansSection extends StatelessWidget {
  const DriverProfileVansSection({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vehicles = profile.vehicles;

    return _ProfileSection(
      title: l10n.driverProfileVansSectionTitle,
      actionLabel: vehicles.isEmpty ? null : l10n.driverProfileSeeAllPhotos,
      onAction: vehicles.isEmpty
          ? null
          : () => _openVanPhotos(context, profile),
      child: vehicles.isEmpty
          ? VanepCard(
              child: Text(
                l10n.driverProfileNoVan,
                style: context.typography.cardSubtitle,
              ),
            )
          : Column(
              children: [
                for (final (index, vehicle) in vehicles.indexed) ...[
                  if (index > 0) const SizedBox(height: 12),
                  _VanCard(
                    vehicle: vehicle,
                    onTap: () => _openVanPhotos(context, profile),
                  ),
                ],
              ],
            ),
    );
  }
}

class _VanCard extends StatelessWidget {
  const _VanCard({required this.vehicle, required this.onTap});

  final DriverProfileVehicle vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final image = apiImageFor(
      context,
      vehicle.photoFrontUrl ?? vehicle.photoSideUrl,
    );

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 148,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image == null)
                const _NoPhotoPlaceholder(iconSize: 40, bottomInset: 28)
              else
                Image(
                  image: image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const _NoPhotoPlaceholder(iconSize: 40, bottomInset: 28),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(14, 34, 14, 12),
                  decoration: image == null
                      ? null
                      : BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              VanepColors.brandNavy.withValues(alpha: 0),
                              VanepColors.brandNavy.withValues(alpha: 0.82),
                            ],
                          ),
                        ),
                  child: Text(
                    formatVanModelYear(l10n, vehicle),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: image == null
                          ? context.palette.textPrimary
                          : VanepColors.onBrand,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverProfileRatingsSection extends StatelessWidget {
  const DriverProfileRatingsSection({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final count = profile.ratingCount ?? profile.ratings.length;
    if (count == 0) return const SizedBox.shrink();

    final previews = profile.ratings.take(_shownReviews).toList();

    return _ProfileSection(
      title: l10n.driverProfileReviewsSectionTitle,
      actionLabel: l10n.driverProfileSeeAllReviews,
      onAction: () => openDriverRatings(context, profile),
      child: previews.isEmpty
          ? const SizedBox.shrink()
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, review) in previews.indexed) ...[
                      if (index > 0) const SizedBox(width: 12),
                      _ReviewCard(review: review),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final DriverProfileRating review;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final comment = review.comment?.trim() ?? '';
    final stars = ratingStars(review.rating);
    return SizedBox(
      width: 280,
      child: VanepCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    review.authorName,
                    style: context.typography.sectionTitle.copyWith(
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatCalendarDate(l10n, review.createdAt.toLocal()),
                  style: context.typography.cardSubtitle.copyWith(fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                5,
                (index) => Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: index < stars
                      ? context.palette.warning
                      : context.palette.divider,
                ),
              ),
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                comment,
                style: context.typography.body.copyWith(
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DriverProfileVerifiedCard extends StatelessWidget {
  const DriverProfileVerifiedCard({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return VanepCard(
      onTap: () =>
          DriverVerificationSheet.show(context, driverName: profile.name),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.palette.successSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.verified_user,
              size: 22,
              color: context.palette.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              l10n.driverProfileVerifiedCardTitle,
              style: context.typography.cardTitle.copyWith(fontSize: 15),
            ),
          ),
          Icon(Icons.chevron_right, color: context.palette.textMuted),
        ],
      ),
    );
  }
}

/// O espaço da foto quando a van ainda não tem nenhuma: cinza com o ícone
/// de van, no padrão dos espaços de foto do app.
class _NoPhotoPlaceholder extends StatelessWidget {
  const _NoPhotoPlaceholder({required this.iconSize, this.bottomInset = 0});

  final double iconSize;

  /// Espaço reservado embaixo (a legenda do card), para o ícone não
  /// encostar nela.
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.avatarPlaceholder,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Center(
          child: Icon(
            Icons.airport_shuttle_rounded,
            size: iconSize,
            color: context.palette.textMuted,
          ),
        ),
      ),
    );
  }
}
