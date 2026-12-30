import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepPhotoEditBadge extends StatelessWidget {
  const VanepPhotoEditBadge({this.size = 28, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: context.palette.action,
          shape: BoxShape.circle,
          border: Border.all(color: context.palette.card, width: 2),
        ),
        child: Icon(
          Icons.photo_camera_outlined,
          size: size * 0.5,
          color: context.palette.onAction,
        ),
      ),
    );
  }
}

class VanepUploadingOverlay extends StatelessWidget {
  const VanepUploadingOverlay({this.shape = BoxShape.rectangle, super.key});

  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VanepColors.photoScrim.withValues(alpha: 0.45),
        shape: shape,
      ),
      child: Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.4,
            color: VanepColors.onBrand,
          ),
        ),
      ),
    );
  }
}
