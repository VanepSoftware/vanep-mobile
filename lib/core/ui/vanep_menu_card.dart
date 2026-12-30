import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class VanepMenuItem {
  const VanepMenuItem({
    required this.label,
    this.icon,
    this.leading,
    this.enabled = true,
    this.isDestructive = false,
    this.subtitle,
    this.warningSubtitle,
    this.detail,
    this.trailing,
    this.trailingIcon = Icons.chevron_right,
    this.content,
    this.semanticsLabel,
    this.onTap,
  }) : assert(icon != null || leading != null, 'A menu item needs a leading');

  final String label;
  final IconData? icon;
  final Widget? leading;
  final bool enabled;
  final bool isDestructive;
  final String? subtitle;
  final String? warningSubtitle;
  final Widget? detail;
  final Widget? trailing;
  final IconData trailingIcon;
  final Widget? content;
  final String? semanticsLabel;
  final VoidCallback? onTap;
}

class VanepMenuCard extends StatelessWidget {
  const VanepMenuCard({required this.items, this.footer, super.key});

  final List<VanepMenuItem> items;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.palette.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
        side: BorderSide(color: context.palette.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 14,
                endIndent: 14,
                color: context.palette.divider,
              ),
            VanepMenuTile(item: items[index]),
          ],
          if (footer case final footer?) ...[
            Divider(height: 1, thickness: 1, color: context.palette.divider),
            footer,
          ],
        ],
      ),
    );
  }
}

class VanepMenuTile extends StatelessWidget {
  const VanepMenuTile({required this.item, super.key});

  final VanepMenuItem item;

  @override
  Widget build(BuildContext context) {
    final enabled = item.enabled;
    final foreground = !enabled
        ? context.palette.textMuted
        : item.isDestructive
        ? context.palette.danger
        : context.palette.textPrimary;
    final iconColor = !enabled
        ? context.palette.textMuted
        : item.isDestructive
        ? context.palette.danger
        : context.palette.textSecondary;
    final iconBackground = item.isDestructive && enabled
        ? context.palette.danger.withValues(alpha: 0.10)
        : context.palette.surface;
    final subtitle = item.subtitle;
    final warningSubtitle = item.warningSubtitle;
    final detail = item.detail;
    final trailing = item.trailing;
    final content = item.content;

    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          item.label,
          style: context.typography.cardTitle.copyWith(color: foreground),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: context.typography.cardSubtitle),
        ],
        if (warningSubtitle != null) ...[
          const SizedBox(height: 3),
          VanepMenuWarningSubtitle(text: warningSubtitle),
        ],
        if (content != null) ...[const SizedBox(height: 6), content],
      ],
    );

    final tile = InkWell(
      onTap: enabled ? item.onTap : null,
      borderRadius: BorderRadius.circular(16),
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              item.leading ??
                  VanepMenuIconCircle(
                    color: iconBackground,
                    child: Icon(item.icon, size: 20, color: iconColor),
                  ),
              const SizedBox(width: 12),
              Expanded(
                child: detail == null
                    ? texts
                    : Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 2,
                        children: [texts, detail],
                      ),
              ),
              if (detail != null) const SizedBox(width: 4),
              if (trailing != null)
                trailing
              else if (!item.isDestructive)
                Icon(
                  item.trailingIcon,
                  color: enabled
                      ? context.palette.textMuted
                      : context.palette.divider,
                ),
            ],
          ),
        ),
      ),
    );
    final semanticsLabel = item.semanticsLabel;
    if (semanticsLabel == null) return tile;
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticsLabel,
      onTap: enabled ? item.onTap : null,
      excludeSemantics: true,
      child: tile,
    );
  }
}

class VanepMenuIconCircle extends StatelessWidget {
  const VanepMenuIconCircle({required this.child, this.color, super.key});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? context.palette.surface,
        shape: BoxShape.circle,
      ),
      child: child,
    );
  }
}

// The leading of an item whose icon has no circle behind it, as wide as the
// avatars of the items around it.
class VanepMenuPlainIcon extends StatelessWidget {
  const VanepMenuPlainIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      child: Icon(icon, size: 22, color: context.palette.textSecondary),
    );
  }
}

class VanepMenuWarningSubtitle extends StatelessWidget {
  const VanepMenuWarningSubtitle({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return VanepMenuIconSubtitle(
      text: text,
      icon: Icons.error_outline,
      color: context.palette.warning,
    );
  }
}

class VanepMenuIconSubtitle extends StatelessWidget {
  const VanepMenuIconSubtitle({
    required this.text,
    required this.icon,
    required this.color,
    super.key,
  });

  final String text;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.typography.cardSubtitle.copyWith(
              color: color,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
