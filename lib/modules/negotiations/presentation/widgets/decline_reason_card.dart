import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

// Why a negotiation ended, with the message of who ended it.
class DeclineReasonCard extends StatelessWidget {
  const DeclineReasonCard({
    required this.icon,
    required this.reason,
    this.note,
    super.key,
  });

  final IconData icon;
  final String reason;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final note = this.note?.trim() ?? '';
    if (note.isEmpty) return VanepNoticeBanner(icon: icon, title: reason);
    final colors = VanepNoticeColors.of(
      context.palette,
      VanepNoticeTone.attention,
    );
    return VanepCard(
      color: colors.surface,
      borderColor: colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: noticeIconSize, color: colors.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  reason,
                  style: context.typography.sectionTitle.copyWith(
                    color: colors.title,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          VanepCard(
            borderColor: colors.border,
            child: Text(
              AppLocalizations.of(context)!.detailQuotedText(note),
              style: context.typography.body.copyWith(
                color: context.palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
