import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/modules/auth/domain/value_objects/account_field.dart';

Key accountFieldKey(AccountField field) => ValueKey(field);

/// Shows [field] when it is out of sight. A field already in view stays put.
Future<void> scrollToField(BuildContext context, AccountField field) async {
  for (final edge in [
    ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    ScrollPositionAlignmentPolicy.keepVisibleAtStart,
  ]) {
    if (!context.mounted) return;
    final target = findDescendant(context, accountFieldKey(field));
    if (target == null) return;
    await Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      alignmentPolicy: edge,
    );
  }
}

// Not a GlobalKey: it would carry the state of a field into the list that
// replaces it, and the restored sign-up would not show.
BuildContext? findDescendant(BuildContext root, Key key) {
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (element.widget.key == key) {
      found = element;
      return;
    }
    element.visitChildren(visit);
  }

  root.visitChildElements(visit);
  return found;
}
