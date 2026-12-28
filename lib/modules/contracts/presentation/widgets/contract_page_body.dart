import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_palette.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_closed_card.dart';
import 'package:vanep_mobile/core/ui/vanep_deadline_card.dart';
import 'package:vanep_mobile/core/ui/vanep_hero.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_inline_note.dart';
import 'package:vanep_mobile/core/ui/vanep_license_plate.dart';
import 'package:vanep_mobile/core/ui/vanep_link_button.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/core/ui/vanep_shortcut_grid.dart';
import 'package:vanep_mobile/core/ui/vanep_timeline.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_labels.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_first_trip_card.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_price_card.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_row_items.dart';

const contractSectionSpacing = 20.0;

const contractButtonSpacing = 10.0;

typedef ContractActionCallback = void Function(ContractAction action);

// Every state of a contract, for both parties: the parts that the state has,
// always in the same order.
class ContractPageBody extends StatelessWidget {
  const ContractPageBody({
    required this.view,
    required this.onAction,
    this.otherProposals,
    super.key,
  });

  final ContractPageView view;
  final ContractActionCallback onAction;
  // Takes no room, not even its spacing, while there is nothing to show.
  final Widget? otherProposals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final price = view.price;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: withSpacing([
        if (view.hero case final hero?) ContractHero(hero: hero),
        if (view.banner case final banner?)
          VanepNoticeBanner(
            tone: banner.tone,
            icon: banner.tone == VanepNoticeTone.info
                ? Icons.info_outline
                : Icons.error_outline,
            title: banner.title,
            message: banner.message,
          ),
        if (view.closure case final closure?)
          VanepClosedCard(
            icon: closure.icon,
            title: closure.title,
            text: closure.text,
            note: l10n.contractCancelledNotValid,
          ),
        if (view.actions.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ContractPageActions(actions: view.actions, onAction: onAction),
              ?otherProposals,
            ],
          ),
        // The new contract celebrates the first trip; the running one starts
        // with who it is with.
        if (view.party?.status == null)
          if (view.firstTrip case final trip?)
            ContractFirstTripCard(trip: trip),
        if (view.party case final party?) ContractPartyCard(party: party),
        if (view.party?.status != null)
          if (view.firstTrip case final trip?)
            ContractFirstTripCard(trip: trip),
        if (view.partyRows.isNotEmpty)
          ContractRowsCard(rows: view.partyRows, onAction: onAction),
        if (view.payment case final payment?)
          ContractPaymentCard(
            payment: payment,
            onSeeInstallments: () => onAction(ContractAction.seeInstallments),
          ),
        if (view.shortcuts.isNotEmpty)
          VanepShortcutGrid(
            shortcuts: [
              for (final action in view.shortcuts)
                VanepShortcut(
                  icon: contractActionIcon(action),
                  label: contractActionLabel(l10n, action),
                  onTap: () => onAction(action),
                ),
            ],
          ),
        if (view.timeline.isNotEmpty)
          VanepSection(
            title: view.hasTimelineTitle ? l10n.contractSignaturesTitle : null,
            child: VanepCard(child: VanepTimeline(entries: view.timeline)),
          ),
        if (view.timelineNote case final note?)
          VanepInlineNote(text: note.text, icon: note.icon),
        if (price != null)
          VanepSection(
            title: l10n.contractSummaryTitle,
            child: ContractPriceCard(
              price: price,
              rows: view.rows,
              onAction: onAction,
            ),
          )
        else ...[
          if (view.facts.isNotEmpty)
            VanepSection(
              title: l10n.contractSummaryTitle,
              child: VanepInfoCard(items: view.facts),
            ),
          if (view.rows.isNotEmpty)
            ContractRowsCard(rows: view.rows, onAction: onAction),
        ],
        if (view.endNote case final note?)
          VanepInlineNote(text: note.text, icon: note.icon),
        if (view.closing case final closing?)
          VanepSecondaryButton(
            label: contractActionLabel(l10n, closing),
            isDestructive: true,
            onPressed: () => onAction(closing),
          ),
      ], contractSectionSpacing),
    );
  }
}

class ContractHero extends StatelessWidget {
  const ContractHero({required this.hero, super.key});

  final ContractHeroView hero;

  @override
  Widget build(BuildContext context) {
    if (!hero.isInCard) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: VanepHero(
          illustration: hero.illustration,
          title: hero.title,
          text: hero.text,
        ),
      );
    }
    final deadline = hero.deadline;
    return VanepHeroCard(
      illustration: hero.illustration,
      title: hero.title,
      text: hero.text,
      deadline: deadline == null
          ? null
          : VanepDeadlineCard(text: deadline.text, isUrgent: deadline.isUrgent),
    );
  }
}

class ContractPageActions extends StatelessWidget {
  const ContractPageActions({
    required this.actions,
    required this.onAction,
    super.key,
  });

  final List<ContractAction> actions;
  final ContractActionCallback onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      spacing: contractButtonSpacing,
      children: [
        for (final (index, action) in actions.indexed)
          if (index == 0)
            VanepPrimaryButton(
              label: contractActionLabel(l10n, action),
              leadingIcon: contractActionIcon(action),
              onPressed: () => onAction(action),
            )
          else
            VanepSecondaryButton(
              label: contractActionLabel(l10n, action),
              icon: contractActionIcon(action),
              onPressed: () => onAction(action),
            ),
      ],
    );
  }
}

Color contractToneColor(VanepPalette palette, ContractTone tone) {
  return switch (tone) {
    ContractTone.positive => palette.success,
    ContractTone.attention => palette.warningText,
    ContractTone.negative => palette.danger,
    ContractTone.neutral => palette.textSecondary,
  };
}

class ContractPartyCard extends StatelessWidget {
  const ContractPartyCard({required this.party, super.key});

  final ContractPartyView party;

  @override
  Widget build(BuildContext context) {
    final status = party.status;
    return VanepCard(
      child: Column(
        children: [
          if (status != null) ...[
            ContractStatusLine(status: status),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              VanepPersonAvatar(name: party.name, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(party.name, style: context.typography.cardTitle),
                    if (party.caption case final caption?) ...[
                      const SizedBox(height: 1),
                      Text(caption, style: context.typography.cardSubtitle),
                    ],
                  ],
                ),
              ),
              if (party.plate case final plate?) ...[
                const SizedBox(width: 12),
                VanepLicensePlate(plate: plate),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class ContractStatusLine extends StatelessWidget {
  const ContractStatusLine({required this.status, super.key});

  final ContractStatusView status;

  @override
  Widget build(BuildContext context) {
    final color = contractToneColor(context.palette, status.tone);
    final style = context.typography.ratingLabel;
    return Row(
      children: [
        Icon(status.icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(status.label, style: style.copyWith(color: color)),
        ),
        if (status.date case final date?) ...[
          const SizedBox(width: 8),
          Text(
            date,
            style: style.copyWith(color: context.palette.textSecondary),
          ),
        ],
      ],
    );
  }
}

// What was agreed; whether it was paid is not known yet.
class ContractPaymentCard extends StatelessWidget {
  const ContractPaymentCard({
    required this.payment,
    required this.onSeeInstallments,
    super.key,
  });

  final ContractPaymentView payment;
  final VoidCallback onSeeInstallments;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepCard(
      child: ContractAmount(
        title: l10n.contractPaymentTitle,
        amount: payment.amount,
        caption: payment.dueDay,
        onSeeInstallments: onSeeInstallments,
      ),
    );
  }
}

class ContractRowsCard extends StatelessWidget {
  const ContractRowsCard({
    required this.rows,
    required this.onAction,
    super.key,
  });

  final List<ContractRowView> rows;
  final ContractActionCallback onAction;

  @override
  Widget build(BuildContext context) {
    return VanepMenuCard(
      items: [
        for (final row in rows)
          contractRowItemOf(context, row, onAction: onAction),
      ],
    );
  }
}

class ContractPageFooter extends StatelessWidget {
  const ContractPageFooter({
    required this.footer,
    required this.onAction,
    this.busyAction,
    super.key,
  });

  final ContractFooterView footer;
  final ContractActionCallback onAction;
  // The action on its way, which spins in its button.
  final ContractAction? busyAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: contractButtonSpacing,
        children: [
          if (footer.primary case final action?)
            VanepPrimaryButton(
              label: contractActionLabel(l10n, action),
              leadingIcon: contractActionIcon(action),
              isLoading: action == busyAction,
              onPressed: footer.isPrimaryEnabled
                  ? () => onAction(action)
                  : null,
            ),
          if (footer.secondary case final action?)
            VanepSecondaryButton(
              label: contractActionLabel(l10n, action),
              icon: contractActionIcon(action),
              isLoading: action == busyAction,
              onPressed: () => onAction(action),
            ),
          if (footer.tertiary case final action?)
            VanepLinkButton(
              label: contractActionLabel(l10n, action),
              leadingIcon: contractActionIcon(action),
              color: context.palette.textSecondary,
              onPressed: () => onAction(action),
            ),
        ],
      ),
    );
  }
}
