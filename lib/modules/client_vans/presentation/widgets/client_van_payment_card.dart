import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/money_formatter.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_card_frame.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

// What was agreed in the contract; what was already paid is not known yet.
class ClientVanPaymentCard extends StatelessWidget {
  const ClientVanPaymentCard({required this.contract, super.key});

  final Contract contract;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ClientVanCardFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClientVanCardHeader(title: l10n.clientVanPaymentTitle),
          const SizedBox(height: 10),
          ClientVanCardValue(
            value: formatMoney(l10n, contract.installmentAmountCents),
          ),
          ClientVanCardCaption(
            text: l10n.clientVanPaymentDueDay(contract.dueDay),
          ),
          const Spacer(),
          Divider(color: context.palette.divider),
          const SizedBox(height: 4),
          ClientVanCardFooter(
            start: l10n.clientVanPaymentInstallments(contract.installments),
            end: l10n.clientVanPaymentTotal(
              formatMoney(l10n, contract.totalAmountCents),
            ),
          ),
        ],
      ),
    );
  }
}
