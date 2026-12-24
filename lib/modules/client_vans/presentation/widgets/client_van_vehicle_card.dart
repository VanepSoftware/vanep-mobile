import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/network/api_image_provider.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_license_plate.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_card_frame.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/drivers/presentation/pages/driver_photo_viewer_page.dart';

// The side shows the whole van, so it comes before the front.
List<DriverPhotoViewerItem> clientVanPhotos(
  AppLocalizations l10n,
  ContractVehicle vehicle,
) {
  return [
    for (final (url, title) in [
      (vehicle.photoSideUrl, l10n.driverVanPhotoSide),
      (vehicle.photoFrontUrl, l10n.driverVanPhotoFront),
    ])
      if (url != null && url.isNotEmpty)
        DriverPhotoViewerItem(url: url, title: title, caption: vehicle.model),
  ];
}

class ClientVanVehicleCard extends StatelessWidget {
  const ClientVanVehicleCard({
    required this.vehicle,
    required this.driverName,
    super.key,
  });

  // Null while the driver did not pick the van of the contract.
  final ContractVehicle? vehicle;
  final String driverName;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vehicle = this.vehicle;
    if (vehicle == null) {
      return VehicleCardLayout(
        color: VanepColors.brandMutedCard,
        picture: const VehicleDrawing(
          asset: VanepIllustrationAsset.vanMissing,
          width: 160,
        ),
        title: l10n.clientVanMissingTitle,
        subtitle: l10n.clientVanMissingMessage(firstNameOf(driverName)),
      );
    }
    final photos = clientVanPhotos(l10n, vehicle);
    return VehicleCardLayout(
      color: VanepColors.brandNavy,
      picture: photos.isEmpty
          ? const VehicleDrawing(asset: VanepIllustrationAsset.vanWhite)
          : VehiclePhoto(photos: photos),
      title: vehicle.model,
      subtitle: vehicle.color,
      trailing: VanepLicensePlate(plate: vehicle.plate),
    );
  }
}

class VehicleCardLayout extends StatelessWidget {
  const VehicleCardLayout({
    required this.color,
    required this.picture,
    required this.title,
    required this.subtitle,
    this.trailing,
    super.key,
  });

  final Color color;
  final Widget picture;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return ClientVanCardFrame(
      color: color,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: picture),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.typography.heading.copyWith(
                          fontSize: 22,
                          height: 1.25,
                          letterSpacing: -0.5,
                          fontWeight: FontWeight.w800,
                          color: VanepColors.onBrand,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.typography.fieldLabel.copyWith(
                          color: VanepColors.onBrandLabel,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 12), trailing],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VehicleDrawing extends StatelessWidget {
  const VehicleDrawing({required this.asset, this.width = 200, super.key});

  final VanepIllustrationAsset asset;
  final double width;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VanepColors.onBrand.withValues(alpha: 0.11),
      child: Center(
        child: VanepIllustration(asset: asset, width: width, isOnBrand: true),
      ),
    );
  }
}

class VehiclePhoto extends StatelessWidget {
  const VehiclePhoto({required this.photos, super.key});

  final List<DriverPhotoViewerItem> photos;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    const drawing = VehicleDrawing(asset: VanepIllustrationAsset.vanWhite);
    void openPhotos() => openDriverPhotoViewer(context, photos: photos);

    return GestureDetector(
      onTap: openPhotos,
      excludeFromSemantics: true,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image(
            image: apiImageFor(context, photos.first.url)!,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            frameBuilder: (_, child, frame, _) =>
                frame == null ? drawing : child,
            errorBuilder: (_, _, _) => drawing,
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IconButton(
              onPressed: openPhotos,
              tooltip: l10n.clientVanOpenPhotos,
              style: IconButton.styleFrom(
                fixedSize: const Size.square(44),
                backgroundColor: Colors.white,
                foregroundColor: VanepColors.brandNavy,
              ),
              icon: const Icon(Icons.photo_library_outlined, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}
