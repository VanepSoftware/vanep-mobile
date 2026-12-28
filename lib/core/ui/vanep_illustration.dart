import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

enum VanepIllustrationAsset {
  contractPreparing('contract_preparing', aspectRatio: 160 / 110),
  contractSigning('contract_signing', aspectRatio: 160 / 110),
  contractWaiting('contract_waiting', aspectRatio: 160 / 110),
  contractClosed('contract_closed', aspectRatio: 160 / 110),
  emailProblem('email_problem', aspectRatio: 160 / 110),
  emailVerificationCode('email_verification_code', aspectRatio: 176 / 140),
  transportSuspended('transport_suspended', aspectRatio: 166 / 110),
  vanWhite('van_white', aspectRatio: 150 / 82),
  vanWhiteBlueStripe('van_white_blue_stripe', aspectRatio: 150 / 82),
  vanBlue('van_blue', aspectRatio: 150 / 82),
  vanMissing('van_missing', aspectRatio: 150 / 82);

  const VanepIllustrationAsset(this.fileName, {required this.aspectRatio});

  final String fileName;
  final double aspectRatio;

  String get path => 'assets/illustrations/$fileName.svg';
}

class VanepIllustration extends StatelessWidget {
  const VanepIllustration({
    required this.asset,
    required this.width,
    this.isOnBrand = false,
    super.key,
  });

  final VanepIllustrationAsset asset;
  final double width;

  // The brand navy is the same in both themes, so the drawing is too.
  final bool isOnBrand;

  @override
  Widget build(BuildContext context) {
    final adaptsToDark =
        !isOnBrand && Theme.of(context).brightness == Brightness.dark;
    return SvgPicture.asset(
      asset.path,
      width: width,
      height: width / asset.aspectRatio,
      excludeFromSemantics: true,
      colorMapper: adaptsToDark
          ? DarkIllustrationColors(card: context.palette.card)
          : null,
    );
  }
}

// The drawings are made for a white card. On a dark one the outline that
// detaches a piece follows the card, and what is navy gets lighter.
@immutable
class DarkIllustrationColors extends ColorMapper {
  const DarkIllustrationColors({required this.card});

  final Color card;

  static const outlineId = 'card-outline';

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (id == outlineId) return card;
    if (elementName == 'ellipse') return const Color(0xFF000000);
    if (color == VanepColors.brandNavy) return const Color(0xFF3B6EA8);
    if (color == VanepColors.plateInk) return const Color(0xFF3A4D64);
    return color;
  }

  @override
  bool operator ==(Object other) =>
      other is DarkIllustrationColors && other.card == card;

  @override
  int get hashCode => card.hashCode;
}
