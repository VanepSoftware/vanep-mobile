import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';

const clientVanCardPadding = EdgeInsets.fromLTRB(20, 18, 20, 18);

class ClientVanCardFrame extends StatelessWidget {
  const ClientVanCardFrame({
    required this.child,
    this.color,
    this.padding = clientVanCardPadding,
    super.key,
  });

  final Widget child;

  // The plain card of the theme when it is null.
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final color = this.color;
    return Material(
      color: color ?? context.palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(vanepDeckCardRadius),
        side: color == null
            ? BorderSide(color: context.palette.cardBorder)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        container: true,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class ClientVanCardHeader extends StatelessWidget {
  const ClientVanCardHeader({
    required this.title,
    this.titleColor,
    this.trailing,
    super.key,
  });

  final String title;
  final Color? titleColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 26),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.typography.cardTitle.copyWith(
                fontSize: 15,
                color: titleColor,
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }
}

// What the card is about, in one big value that shrinks before it wraps.
class ClientVanCardValue extends StatelessWidget {
  const ClientVanCardValue({
    required this.value,
    this.fontSize = 46,
    this.color,
    super.key,
  });

  final String value;
  final double fontSize;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        value,
        maxLines: 1,
        style: context.typography.pageTitle.copyWith(
          fontSize: fontSize,
          height: 1.1,
          letterSpacing: -1.5,
          color: color,
        ),
      ),
    );
  }
}

class ClientVanCardCaption extends StatelessWidget {
  const ClientVanCardCaption({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.typography.fieldLabel.copyWith(
        fontSize: 16,
        color: context.palette.textSecondary,
      ),
    );
  }
}

class ClientVanCardFooter extends StatelessWidget {
  const ClientVanCardFooter({
    required this.start,
    required this.end,
    super.key,
  });

  final String start;
  final String end;

  @override
  Widget build(BuildContext context) {
    final style = context.typography.ratingLabel.copyWith(
      fontWeight: FontWeight.w600,
      color: context.palette.textSecondary,
    );
    Widget buildLabel(String text) {
      return Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: style),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      spacing: 8,
      children: [buildLabel(start), buildLabel(end)],
    );
  }
}
