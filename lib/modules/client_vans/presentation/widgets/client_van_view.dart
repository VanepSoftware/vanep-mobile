import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card_deck.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_coming_soon_page.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/value_objects/client_van_stage.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/core/phone/phone_call_launcher.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/pages/client_van_documents_page.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_contract_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_driver_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_payment_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_rating_sheet.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_schedules_sheet.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_shortcuts.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_state_view.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_trip_card.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_vehicle_card.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract.dart';

const clientVanSectionGap = 16.0;

// Everything the family sees about one van, from the quote to the end of the
// contract.
class ClientVanView extends StatelessWidget {
  const ClientVanView({
    required this.van,
    required this.now,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final DateTime now;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final contract = van.contract;
    final stage = clientVanStageOf(van, now);
    if (contract == null || stage == ClientVanStage.negotiating) {
      return ClientVanNegotiatingView(van: van, actions: actions);
    }
    return switch (stage) {
      ClientVanStage.inForce => ClientVanInForceView(
        van: van,
        contract: contract,
        now: now,
        actions: actions,
      ),
      ClientVanStage.upcoming => ClientVanUpcomingView(
        van: van,
        contract: contract,
        now: now,
        actions: actions,
      ),
      _ => ClientVanContractStateView(
        van: van,
        contract: contract,
        stage: stage,
        now: now,
        actions: actions,
      ),
    };
  }
}

class ClientVanInForceView extends StatelessWidget {
  const ClientVanInForceView({
    required this.van,
    required this.contract,
    required this.now,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final Contract contract;
  final DateTime now;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final menu = ClientVanMenu(van: van, contract: contract, actions: actions);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: withSpacing([
        VanepCardDeck(
          cards: [
            ClientVanVehicleCard(
              vehicle: contract.vehicle,
              driverName: van.driver.name,
            ),
            ClientVanTripCard(contract: contract, now: now),
            ClientVanPaymentCard(contract: contract),
            ClientVanContractCard(contract: contract, now: now),
          ],
        ),
        ClientVanShortcuts(
          shortcuts: [
            ClientVanShortcut(
              icon: Icons.event_busy_outlined,
              label: l10n.clientVansReportAbsenceTitle,
              onTap: () => openClientVanFeatureSoon(
                context,
                l10n.clientVansReportAbsenceTitle,
              ),
            ),
            ClientVanShortcut(
              icon: Icons.departure_board_outlined,
              label: l10n.clientVansSchedulesTitle,
              onTap: () => showClientVanSchedules(context, contract.items),
            ),
            ClientVanShortcut(
              icon: Icons.edit_location_alt_outlined,
              label: l10n.clientVansAdjustStopTitle,
              onTap: () => openClientVanFeatureSoon(
                context,
                l10n.clientVansAdjustStopTitle,
              ),
            ),
          ],
        ),
        ClientVanContactCard(van: van, actions: actions),
        VanepMenuCard(
          items: [
            menu.buildContract(context, status: l10n.contractStatusActive),
            menu.buildPayments(context),
            menu.buildDocuments(context),
            menu.buildSoon(
              context,
              icon: Icons.history_rounded,
              label: l10n.clientVansTripHistoryTitle,
            ),
            menu.buildItem(
              icon: Icons.star_outline_rounded,
              label: l10n.clientVansRateDriverTitle(van.driver.name),
              onTap: () => showDriverRatingSheet(context, van.driver),
            ),
          ],
        ),
        const ClientVanCancelButton(),
      ], clientVanSectionGap),
    );
  }
}

class ClientVanUpcomingView extends StatelessWidget {
  const ClientVanUpcomingView({
    required this.van,
    required this.contract,
    required this.now,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final Contract contract;
  final DateTime now;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final menu = ClientVanMenu(van: van, contract: contract, actions: actions);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: withSpacing([
        VanepCardDeck(
          cards: [FirstVanTripCard(contract: contract, now: now)],
        ),
        ClientVanContactCard(van: van, actions: actions),
        VanepMenuCard(
          items: [
            menu.buildContract(context, status: l10n.contractStatusSigned),
            menu.buildPayments(context),
            menu.buildDocuments(context),
          ],
        ),
        const ClientVanCancelButton(),
      ], clientVanSectionGap),
    );
  }
}

class ClientVanContactCard extends StatelessWidget {
  const ClientVanContactCard({
    required this.van,
    required this.actions,
    super.key,
  });

  final ClientVan van;
  final ClientVanActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final phone = callablePhoneOf(van.driver.phone);
    return ClientVanDriverCard(
      driver: van.driver,
      onChat: () => actions.onChat(van),
      onCall: phone == null
          ? null
          : () => callPhoneOrShowNumber(
              context,
              phone,
              title: l10n.clientVanDriverPhoneTitle,
            ),
    );
  }
}

class ClientVanMenu {
  const ClientVanMenu({
    required this.van,
    required this.contract,
    required this.actions,
  });

  final ClientVan van;
  final Contract contract;
  final ClientVanActions actions;

  VanepMenuItem buildContract(BuildContext context, {required String status}) {
    final l10n = AppLocalizations.of(context)!;
    return buildItem(
      icon: Icons.receipt_long_outlined,
      label: l10n.clientVansContractRowTitle,
      detail: VanepChip(
        label: status,
        background: context.palette.successSurface,
        foreground: context.palette.success,
      ),
      onTap: () => actions.onOpenContract(contract.token),
    );
  }

  VanepMenuItem buildPayments(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return buildItem(
      icon: Icons.payments_outlined,
      label: l10n.clientVansPaymentsRowTitle,
      detail: Text(
        l10n.clientVanPaymentDueDay(contract.dueDay),
        style: context.typography.cardSubtitle.copyWith(fontSize: 14),
      ),
      onTap: () =>
          openClientVanFeatureSoon(context, l10n.clientVansPaymentsRowTitle),
    );
  }

  VanepMenuItem buildDocuments(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return buildItem(
      icon: Icons.verified_user_outlined,
      label: l10n.clientVansDocumentsTitle,
      onTap: () => openClientVanDocuments(
        context,
        van: van,
        contractToken: contract.token,
      ),
    );
  }

  VanepMenuItem buildSoon(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    return buildItem(
      icon: icon,
      label: label,
      onTap: () => openClientVanFeatureSoon(context, label),
    );
  }

  VanepMenuItem buildItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Widget? detail,
  }) {
    return VanepMenuItem(
      label: label,
      leading: VanepIconBadge(
        icon: icon,
        size: 36,
        tone: VanepIconBadgeTone.neutral,
      ),
      detail: detail,
      onTap: onTap,
    );
  }
}

class ClientVanCancelButton extends StatelessWidget {
  const ClientVanCancelButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepSecondaryButton(
      label: l10n.clientVansCancelContractTitle,
      icon: Icons.cancel_outlined,
      isDestructive: true,
      onPressed: () =>
          openClientVanFeatureSoon(context, l10n.clientVansCancelContractTitle),
    );
  }
}

Future<void> openClientVanFeatureSoon(BuildContext context, String title) {
  return openComingSoonPage(
    context,
    title: title,
    message: AppLocalizations.of(context)!.comingSoon,
  );
}
