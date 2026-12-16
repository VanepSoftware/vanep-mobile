import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/accept_rejection_labels.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/accept_rejection.dart';

Future<AcceptRejectionAction?> showAcceptRejectionSheet(
  BuildContext context, {
  required AcceptRejection rejection,
  required Proposal proposal,
}) async {
  final copy = acceptRejectionCopyOf(
    AppLocalizations.of(context)!,
    rejection,
    proposal,
  );
  if (copy == null) return null;
  return showVanepSheet<AcceptRejectionAction>(
    context: context,
    builder: (_) => AcceptRejectionSheet(copy: copy),
  );
}

class AcceptRejectionSheet extends StatelessWidget {
  const AcceptRejectionSheet({required this.copy, super.key});

  final AcceptRejectionCopy copy;

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return VanepSheetLayout(
      title: copy.title,
      secondaryLabel: copy.dismissLabel,
      onSecondary: navigator.pop,
      primaryLabel: copy.actionLabel,
      onPrimary: () => navigator.pop(copy.action),
      children: [
        Text(
          copy.message,
          style: context.typography.body.copyWith(height: 1.4),
        ),
      ],
    );
  }
}
