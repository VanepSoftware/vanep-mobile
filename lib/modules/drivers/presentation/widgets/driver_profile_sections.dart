import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/network/api_image_provider.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_photo_slot.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/drivers/presentation/formatters/driver_profile_formatters.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_ratings_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_van_photos_page.dart';
import 'package:vanep_mobile/modules/drivers/presentation/widgets/driver_verification_sheet.dart';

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
          height: 210,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photos.isEmpty)
                const DriverVanPhotoPlaceholder()
              else
                PageView.builder(
                  controller: _controller,
                  itemCount: photos.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final entry = photos[index];
                    final image = apiImageFor(context, entry.url);
                    if (image == null) {
                      return const DriverVanPhotoPlaceholder();
                    }
                    return Image(
                      image: image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const DriverVanPhotoPlaceholder(),
                    );
                  },
                ),
              if (photos.isNotEmpty)
                Positioned(
                  right: 16,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: VanepColors.photoScrim.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 14,
                          color: VanepColors.onBrand,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.driverProfilePhotoCounter(_index + 1, photos.length),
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

    return VanepCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _ProfilePhotoAvatar(profile: profile, tone: tone),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        profile.name,
                        style: context.typography.cardTitle.copyWith(
                          fontSize: 18,
                        ),
                      ),
                    ),
                    if (profile.verified) ...[
                      const SizedBox(width: 6),
                      Icon(
                        Icons.verified,
                        size: 18,
                        color: context.palette.action,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 4,
                  children: [
                    if (rating != null) ...[
                      Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: context.palette.warning,
                      ),
                      Text(
                        formatDriverRating(l10n, rating),
                        style: context.typography.ratingLabel.copyWith(
                          fontSize: 13.5,
                        ),
                      ),
                      if (count != null && count > 0)
                        Text(
                          '· ${l10n.driverProfileReviewsCount(count)}',
                          style: context.typography.cardSubtitle,
                        ),
                    ] else
                      Text(
                        l10n.findVanNewOnVanep,
                        style: context.typography.cardSubtitle,
                      ),
                  ],
                ),
                if (experience != null && experience > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    l10n.driverProfileExperience(experience),
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePhotoAvatar extends StatelessWidget {
  const _ProfilePhotoAvatar({required this.profile, required this.tone});

  final DriverProfile profile;
  final ({Color surface, Color text}) tone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photoUrl = profile.photoUrl;
    final avatar = VanepAvatar(
      photoUrl: photoUrl,
      size: 56,
      initials: vanepInitialOf(profile.name),
      backgroundColor: tone.surface,
      foregroundColor: tone.text,
    );
    if (photoUrl == null || photoUrl.isEmpty) return avatar;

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

class DriverProfileVacanciesCard extends StatelessWidget {
  const DriverProfileVacanciesCard({required this.profile, super.key});

  final DriverProfile profile;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vacancies = profile.shiftVacancies;

    final rows = <Widget>[
      if (vacancies.isNotEmpty)
        for (final vacancy in vacancies) _ShiftVacancyRow(vacancy: vacancy)
      else
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: profile.available
                      ? context.palette.success
                      : context.palette.danger,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                profile.available
                    ? l10n.findVanSpotsAvailable
                    : l10n.findVanSpotsFull,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: profile.available
                      ? context.palette.success
                      : context.palette.danger,
                ),
              ),
            ],
          ),
        ),
    ];

    return VanepSection(
      title: l10n.driverProfileVacanciesSectionTitle,
      child: _DividedCard(children: rows),
    );
  }
}

class _ShiftVacancyRow extends StatelessWidget {
  const _ShiftVacancyRow({required this.vacancy});

  final DriverShiftVacancy vacancy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final spots = vacancy.spots;
    final String statusLabel;
    final Color statusColor;

    if (vacancy.status != null && vacancy.status!.isNotEmpty) {
      statusLabel = vacancy.status!;
      statusColor = (spots ?? 1) <= 0
          ? context.palette.textPrimary
          : spots == 1
          ? context.palette.warning
          : context.palette.success;
    } else if (spots == null || spots <= 0) {
      statusLabel = l10n.driverProfileShiftFull;
      statusColor = context.palette.textPrimary;
    } else {
      statusLabel = l10n.driverProfileShiftVacancyAvailable(spots);
      statusColor = spots == 1
          ? context.palette.warning
          : context.palette.success;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              vacancy.shift,
              style: context.typography.body.copyWith(
                fontSize: 14,
                color: context.palette.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            statusLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: statusColor,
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

    return VanepSection(
      title: l10n.driverProfileVansSectionTitle,
      child: vehicles.isEmpty
          ? VanepCard(
              child: Text(
                l10n.driverProfileNoVan,
                style: context.typography.cardSubtitle,
              ),
            )
          : _DividedCard(
              children: [
                for (final vehicle in vehicles)
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => DriverVanPhotosPage(profile: profile),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          _VehicleThumbnail(vehicle: vehicle),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  formatVanModelYear(l10n, vehicle),
                                  style: context.typography.cardTitle.copyWith(
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatVanPublicSubtitle(l10n, vehicle),
                                  style: context.typography.cardSubtitle,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right,
                            color: context.palette.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _VehicleThumbnail extends StatelessWidget {
  const _VehicleThumbnail({required this.vehicle});

  final DriverProfileVehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final url = vehicle.photoFrontUrl ?? vehicle.photoSideUrl;
    final image = apiImageFor(context, url);

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: 64,
        height: 42,
        child: image == null
            ? const DriverVanPhotoPlaceholder()
            : Image(
                image: image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const DriverVanPhotoPlaceholder(),
              ),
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
    final areas = formatServiceAreaList(profile.serviceAreas);
    final workStart = profile.workStartTime;
    final workEnd = profile.workEndTime;
    final workDays = profile.workDays;
    final waitMinutes = profile.waitToleranceMinutes;

    final rows = <({String label, String value})>[
      if (areas.isNotEmpty)
        (label: l10n.driverProfileServiceAreasLabel, value: areas),
      if (workStart != null && workEnd != null)
        (
          label: l10n.driverProfileWorkHoursLabel,
          value: workDays != null && workDays.isNotEmpty
              ? l10n.driverProfileWorkHoursValue(workStart, workEnd, workDays)
              : '$workStart às $workEnd',
        ),
      if (waitMinutes != null)
        (
          label: l10n.driverProfileWaitToleranceLabel,
          value: l10n.driverProfileWaitToleranceValue(waitMinutes),
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: VanepSection(
        title: l10n.driverProfileServiceSectionTitle,
        child: _DividedCard(
          children: [
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.label,
                      style: context.typography.body.copyWith(
                        fontSize: 14,
                        color: context.palette.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        row.value,
                        textAlign: TextAlign.right,
                        style: context.typography.body.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: context.palette.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
      onTap: () => DriverVerificationSheet.show(
        context,
        driverName: profile.name,
      ),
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
              size: 20,
              color: context.palette.success,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.driverProfileVerifiedCardTitle,
                  style: context.typography.cardTitle.copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.driverProfileVerifiedCardSubtitle,
                  style: context.typography.cardSubtitle,
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: context.palette.textMuted),
        ],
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
    final hasDetail =
        profile.ratings.isNotEmpty || profile.ratingBreakdown.isNotEmpty;
    if (profile.rating == null && !hasDetail) {
      return const SizedBox.shrink();
    }

    final rating = profile.rating;
    final count = profile.ratingCount ?? profile.ratings.length;
    final previews = profile.ratings.take(2).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: VanepSection(
        title: l10n.driverProfileReviewsSectionTitle,
        actionLabel: hasDetail ? l10n.driverProfileSeeAllReviews : null,
        onAction: hasDetail
            ? () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DriverRatingsPage(profile: profile),
                  ),
                )
            : null,
        child: _DividedCard(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    rating != null ? formatDriverRating(l10n, rating) : '—',
                    style: context.typography.pageTitle.copyWith(
                      fontSize: 28,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StarRatingRow(
                        filledCount: rating?.round() ?? 0,
                        size: 15,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        count > 0
                            ? l10n.driverProfileReviewsCount(count)
                            : l10n.findVanNewOnVanep,
                        style: context.typography.cardSubtitle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            for (final review in previews)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            review.authorName,
                            style: context.typography.sectionTitle.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                        if (review.dateLabel.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            review.dateLabel,
                            style: context.typography.cardSubtitle.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    _StarRatingRow(filledCount: review.stars, size: 14),
                    if (review.comment.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        review.comment,
                        style: context.typography.body.copyWith(
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DividedCard extends StatelessWidget {
  const _DividedCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return VanepCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(height: 1, color: context.palette.divider),
          ],
        ],
      ),
    );
  }
}

class _StarRatingRow extends StatelessWidget {
  const _StarRatingRow({required this.filledCount, required this.size});

  final int filledCount;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (index) => Icon(
          Icons.star_rounded,
          size: size,
          color: index < filledCount
              ? context.palette.warning
              : context.palette.divider,
        ),
      ),
    );
  }
}

class DriverVanPhotoPlaceholder extends StatelessWidget {
  const DriverVanPhotoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: context.palette.avatarPlaceholder,
      child: const VanepPhotoPlaceholder(icon: Icons.directions_bus_outlined),
    );
  }
}
