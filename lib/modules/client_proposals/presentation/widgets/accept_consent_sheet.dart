import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/accept_consent_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';

Future<ChildDataConsent?> showAcceptConsentSheet(BuildContext context) {
  return showVanepSheet<ChildDataConsent>(
    context: context,
    builder: (_) => BlocProvider<AcceptConsentCubit>(
      create: (_) => AcceptConsentCubit(),
      child: const AcceptConsentSheet(),
    ),
  );
}

class AcceptConsentSheet extends StatelessWidget {
  const AcceptConsentSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final navigator = Navigator.of(context);
    final cubit = context.watch<AcceptConsentCubit>();
    final consent = cubit.consent;
    return VanepSheetLayout(
      title: l10n.proposalAcceptSheetTitle,
      secondaryLabel: l10n.proposalConfirmBack,
      onSecondary: navigator.pop,
      primaryLabel: l10n.proposalDetailAccept,
      primaryIcon: Icons.check,
      onPrimary: consent == null ? null : () => navigator.pop(consent),
      children: [
        VanepCheckboxTile(
          outlined: true,
          label: l10n.proposalAcceptConsent,
          hint: l10n.proposalAcceptConsentHint,
          value: cubit.state,
          onChanged: cubit.changeChecked,
        ),
      ],
    );
  }
}
