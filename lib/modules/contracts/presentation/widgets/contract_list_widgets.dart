import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_skeleton.dart';
import 'package:vanep_mobile/core/ui/vanep_status_text.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_list_row_view.dart';

class ContractListCard extends StatelessWidget {
  const ContractListCard({
    required this.rows,
    required this.onRowTapped,
    this.footer,
    super.key,
  });

  final List<ContractListRowView> rows;
  final ValueChanged<ContractListRowView> onRowTapped;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return VanepMenuCard(
      footer: footer,
      items: [
        for (final row in rows)
          contractListMenuItem(context, row, onTap: () => onRowTapped(row)),
      ],
    );
  }
}

VanepMenuItem contractListMenuItem(
  BuildContext context,
  ContractListRowView row, {
  required VoidCallback onTap,
}) {
  final badge = row.badge;
  return VanepMenuItem(
    label: row.title,
    subtitle: row.subtitle,
    leading: VanepInitialAvatar(
      name: row.title,
      seed: row.token,
      muted: row.isClosed,
    ),
    trailing: badge == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VanepStatusText(
                text:
                    row.badgeText ??
                    contractListBadgeLabel(
                      AppLocalizations.of(context)!,
                      badge,
                    ),
                color: contractListBadgeColor(context, badge),
              ),
              Icon(Icons.chevron_right, color: context.palette.textMuted),
            ],
          ),
    onTap: onTap,
  );
}

String contractListBadgeLabel(AppLocalizations l10n, ContractListBadge badge) {
  return switch (badge) {
    ContractListBadge.sign => l10n.contractListSign,
    ContractListBadge.waiting => l10n.contractListWaiting,
    ContractListBadge.upcoming ||
    ContractListBadge.active => l10n.contractListActive,
    ContractListBadge.suspended => l10n.contractListSuspended,
  };
}

Color contractListBadgeColor(BuildContext context, ContractListBadge badge) {
  final palette = context.palette;
  return switch (badge) {
    ContractListBadge.sign => palette.warning,
    ContractListBadge.active => palette.success,
    ContractListBadge.upcoming => palette.textSecondary,
    ContractListBadge.waiting ||
    ContractListBadge.suspended => palette.textSecondary,
  };
}

class ContractListSkeleton extends StatelessWidget {
  const ContractListSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return VanepSkeletonList(
      count: 5,
      spacing: 12,
      buildPlaceholder: (_) => const Row(
        children: [
          Bone.circle(size: 40),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone.text(words: 2, fontSize: 16),
                SizedBox(height: 4),
                Bone.text(words: 3, fontSize: 13),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ContractClosedCard extends StatelessWidget {
  const ContractClosedCard({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return VanepMenuCard(
      items: [
        VanepMenuItem(
          icon: Icons.inventory_2_outlined,
          label: AppLocalizations.of(context)!.contractListClosedTitle,
          onTap: onTap,
        ),
      ],
    );
  }
}

class ContractLoadingMore extends StatelessWidget {
  const ContractLoadingMore({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: CircularProgressIndicator(color: context.palette.action),
      ),
    );
  }
}
