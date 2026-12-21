import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/installments_formatter.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/accept_consent_cubit.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/child_data_consent.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

Future<ChildDataConsent?> showAcceptConsentSheet(
  BuildContext context, {
  required String driverName,
  required Proposal proposal,
}) {
  return showVanepSheet<ChildDataConsent>(
    context: context,
    builder: (_) => BlocProvider<AcceptConsentCubit>(
      create: (_) => AcceptConsentCubit(),
      child: AcceptConsentSheet(driverName: driverName, proposal: proposal),
    ),
  );
}

class AcceptConsentSheet extends StatelessWidget {
  const AcceptConsentSheet({
    required this.driverName,
    required this.proposal,
    super.key,
  });

  final String driverName;
  final Proposal proposal;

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
      onPrimary: consent == null ? null : () => navigator.pop(consent),
      children: [
        VanepCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
          child: Column(
            children: [
              DetailInfoRow(
                label: l10n.proposalAcceptSheetDriver,
                values: [driverName],
              ),
              Divider(height: 14, color: context.palette.divider),
              DetailInfoRow(
                label: l10n.proposalAcceptSheetAmount,
                values: [
                  formatInstallments(
                    l10n,
                    proposal.installments,
                    proposal.installmentAmountCents,
                  ),
                ],
              ),
              Divider(height: 14, color: context.palette.divider),
              DetailInfoRow(
                label: l10n.proposalAcceptSheetStart,
                values: [formatCalendarDate(l10n, proposal.startsOn)],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
