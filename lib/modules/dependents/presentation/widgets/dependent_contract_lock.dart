import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependent_van_card.dart';

const gapsEditableUnderContract = {ContractReadinessField.birthDate};

// Null also while the vans are not loaded: the API still refuses the change.
Contract? findContractInProgress(BuildContext context, Dependent dependent) {
  final vans = findClientVansCubit(context)?.state.vans ?? const [];
  return findVanForDependent(vans, dependent)?.contract;
}

Future<bool> showContractRemovalNotice(
  BuildContext context,
  Dependent dependent,
) {
  final l10n = AppLocalizations.of(context)!;
  return showVanepNoticeSheet(
    context: context,
    illustration: VanepIllustrationAsset.contractInProgress,
    title: l10n.dependentContractInProgress,
    text: l10n.dependentContractBlocksRemoval(
      dependentFirstName(dependent.name),
    ),
    actionLabel: l10n.dependentContractOpen,
    dismissLabel: l10n.dependentContractNotNow,
  );
}

Future<void> showContractChangeNotice(
  BuildContext context, {
  required String text,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final wantsChange = await showVanepNoticeSheet(
    context: context,
    illustration: VanepIllustrationAsset.contractLocked,
    title: l10n.dependentContractInProgress,
    text: text,
    actionLabel: l10n.dependentContractRequestChange,
    actionIcon: Icons.edit_document,
    dismissLabel: l10n.dependentContractNotNow,
  );
  if (!wantsChange || !context.mounted) return;
  await openComingSoonPage(
    context,
    title: l10n.dependentContractRequestChange,
    message: l10n.comingSoon,
  );
}

// Shows the child as it is, but any tap on it goes to onLockedTap. A screen
// reader keeps reading the child item by item; the locked save explains why.
class DependentLockedArea extends StatelessWidget {
  const DependentLockedArea({
    required this.onLockedTap,
    required this.child,
    super.key,
  });

  final VoidCallback? onLockedTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onLockedTap == null) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onLockedTap,
      child: AbsorbPointer(child: child),
    );
  }
}
