import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/network/api_image_provider.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/drivers/presentation/formatters/driver_profile_formatters.dart';

class DriverPhotoViewerItem {
  const DriverPhotoViewerItem({
    required this.url,
    required this.title,
    required this.caption,
  });

  final String url;
  final String title;
  final String caption;
}

List<DriverPhotoViewerItem> driverVehicleViewerItems(
  List<DriverVehiclePhotoEntry> photos,
) => [
  for (final photo in photos)
    DriverPhotoViewerItem(
      url: photo.url,
      title: photo.slotLabel,
      caption: photo.vanTitle,
    ),
];

Future<void> openDriverPhotoViewer(
  BuildContext context, {
  required List<DriverPhotoViewerItem> photos,
  int initialIndex = 0,
}) {
  if (photos.isEmpty) return Future<void>.value();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) =>
          DriverPhotoViewerPage(photos: photos, initialIndex: initialIndex),
    ),
  );
}

class DriverPhotoViewerPage extends StatefulWidget {
  const DriverPhotoViewerPage({
    required this.photos,
    this.initialIndex = 0,
    super.key,
  });

  final List<DriverPhotoViewerItem> photos;
  final int initialIndex;

  @override
  State<DriverPhotoViewerPage> createState() => _DriverPhotoViewerPageState();
}

class _DriverPhotoViewerPageState extends State<DriverPhotoViewerPage> {
  late final PageController _controller;
  late int _index;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.photos.length - 1);
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final photos = widget.photos;
    final current = photos[_index];
    final onPhoto = context.typography.body.copyWith(
      color: VanepColors.onBrand,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
              child: Row(
                children: [
                  IconButton(
                    tooltip: l10n.driverPhotoViewerClose,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: VanepColors.onBrand),
                  ),
                  Expanded(
                    child: Text(
                      l10n.driverProfilePhotoCounter(
                        _index + 1,
                        photos.length,
                      ),
                      textAlign: TextAlign.center,
                      style: onPhoto.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
                itemCount: photos.length,
                onPageChanged: (index) => setState(() {
                  _index = index;
                  _zoomed = false;
                }),
                itemBuilder: (context, index) => _ZoomablePhoto(
                  key: ValueKey(photos[index].url),
                  url: photos[index].url,
                  semanticLabel:
                      '${photos[index].title}, ${photos[index].caption}',
                  onZoomChanged: (zoomed) {
                    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.title,
                    style: onPhoto.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    current.caption,
                    style: onPhoto.copyWith(
                      color: VanepColors.onBrand.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
            if (photos.length > 1)
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  itemCount: photos.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) => _Thumbnail(
                    key: ValueKey('driver-photo-thumb-$index'),
                    url: photos[index].url,
                    selected: index == _index,
                    semanticLabel: photos[index].title,
                    onTap: () => _goTo(index),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                l10n.driverPhotoViewerZoomHint,
                textAlign: TextAlign.center,
                style: onPhoto.copyWith(
                  fontSize: 12,
                  color: VanepColors.onBrand.withValues(alpha: 0.72),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomablePhoto extends StatefulWidget {
  const _ZoomablePhoto({
    required this.url,
    required this.semanticLabel,
    required this.onZoomChanged,
    super.key,
  });

  final String url;
  final String semanticLabel;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomablePhoto> createState() => _ZoomablePhotoState();
}

class _ZoomablePhotoState extends State<_ZoomablePhoto> {
  final TransformationController _transformation = TransformationController();

  @override
  void dispose() {
    _transformation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = apiImageFor(context, widget.url);
    const broken = Icon(
      Icons.broken_image_outlined,
      size: 40,
      color: VanepColors.onBrand,
    );

    return InteractiveViewer(
      transformationController: _transformation,
      maxScale: 5,
      onInteractionEnd: (_) => widget.onZoomChanged(
        _transformation.value.getMaxScaleOnAxis() > 1,
      ),
      child: Center(
        child: image == null
            ? broken
            : Image(
                image: image,
                fit: BoxFit.contain,
                semanticLabel: widget.semanticLabel,
                errorBuilder: (_, _, _) => broken,
              ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({
    required this.url,
    required this.selected,
    required this.semanticLabel,
    required this.onTap,
    super.key,
  });

  final String url;
  final bool selected;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final image = apiImageFor(context, url);

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: selected ? 1 : 0.5,
          child: Container(
            width: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? VanepColors.onBrand : Colors.transparent,
                width: 2,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: image == null
                ? ColoredBox(color: context.palette.avatarPlaceholder)
                : Image(
                    image: image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        ColoredBox(color: context.palette.avatarPlaceholder),
                  ),
          ),
        ),
      ),
    );
  }
}
