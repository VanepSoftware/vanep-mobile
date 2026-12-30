import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

enum VanepIllustrationAsset {
  proposalNone('proposal_none'),
  requestSent('request_sent'),
  proposalUnanswered('proposal_unanswered'),
  proposalChanged('proposal_changed'),
  proposalExpired('proposal_expired'),
  negotiationNone('negotiation_none'),
  scheduleTaken('schedule_taken'),
  addressMissing('address_missing'),
  driverUnderReview('driver_under_review'),
  documentProblem('document_problem'),
  vanFull('van_full'),
  vanUnregistered('van_unregistered'),
  proposalAccepted('proposal_accepted'),
  contractPreparing('contract_preparing'),
  contractProblem('contract_problem'),
  contractSigning('contract_signing'),
  contractWaiting('contract_waiting'),
  contractSigned('contract_signed'),
  contractCancelled('contract_cancelled'),
  contractNone('contract_none'),
  contractClosed('contract_closed'),
  contractInProgress('contract_in_progress'),
  contractLocked('contract_locked'),
  signatureUnavailable('signature_unavailable'),
  emailProblem('email_problem'),
  emailVerificationCode('email_verification_code', aspectRatio: 176 / 140),
  loadFailed('load_failed', aspectRatio: 96 / 60),
  transportSuspended('transport_suspended', aspectRatio: 166 / 110),
  vanWhite('van_white', aspectRatio: 150 / 82),
  vanWhiteBlueStripe('van_white_blue_stripe', aspectRatio: 150 / 82),
  vanBlue('van_blue', aspectRatio: 150 / 82),
  vanMissing('van_missing', aspectRatio: 150 / 82);

  const VanepIllustrationAsset(this.fileName, {this.aspectRatio = 160 / 110});

  final String fileName;
  final double aspectRatio;

  String get path => 'assets/illustrations/$fileName.svg';
}

// What is behind the drawing. The outline that detaches a piece of it has the
// color of the backdrop, and the brand navy is the same in both themes.
enum VanepIllustrationBackdrop { card, page, brand }

class VanepIllustration extends StatelessWidget {
  const VanepIllustration({
    required this.asset,
    required this.width,
    this.backdrop = VanepIllustrationBackdrop.card,
    super.key,
  });

  final VanepIllustrationAsset asset;
  final double width;
  final VanepIllustrationBackdrop backdrop;

  @override
  Widget build(BuildContext context) {
    final outline = switch (backdrop) {
      VanepIllustrationBackdrop.card => context.palette.card,
      VanepIllustrationBackdrop.page => context.palette.surface,
      VanepIllustrationBackdrop.brand => null,
    };
    return SvgPicture.asset(
      asset.path,
      width: width,
      height: width / asset.aspectRatio,
      excludeFromSemantics: true,
      colorMapper: outline == null
          ? null
          : IllustrationColors(
              outline: outline,
              isDark: Theme.of(context).brightness == Brightness.dark,
            ),
    );
  }
}

@immutable
class IllustrationColors extends ColorMapper {
  const IllustrationColors({required this.outline, required this.isDark});

  final Color outline;
  final bool isDark;

  static const outlineId = 'card-outline';

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (id == outlineId) return outline;
    if (!isDark) return color;
    if (elementName == 'ellipse') return const Color(0xFF000000);
    if (color == VanepColors.brandNavy) return const Color(0xFF3B6EA8);
    if (color == VanepColors.plateInk) return const Color(0xFF3A4D64);
    return color;
  }

  @override
  bool operator ==(Object other) =>
      other is IllustrationColors &&
      other.outline == outline &&
      other.isDark == isDark;

  @override
  int get hashCode => Object.hash(outline, isDark);
}
