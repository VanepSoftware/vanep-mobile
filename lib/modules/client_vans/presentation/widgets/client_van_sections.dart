import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_student_rows.dart';
import 'package:vanep_mobile/modules/dependents/presentation/formatters/dependent_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';

class ClientVanGroupedSection extends StatelessWidget {
  const ClientVanGroupedSection({
    required this.title,
    required this.rows,
    super.key,
  });

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: context.typography.sectionTitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: context.palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: context.palette.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: context.palette.divider,
                  ),
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class ClientVanMenuRow extends StatelessWidget {
  const ClientVanMenuRow({
    required this.leading,
    required this.title,
    this.onTap,
    super.key,
  });

  final Widget leading;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: context.typography.cardTitle.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              color: context.palette.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class ClientVanIconLeading extends StatelessWidget {
  const ClientVanIconLeading({required this.icon, super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: context.palette.surface,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: context.palette.textSecondary),
    );
  }
}

class ClientVanDependentsSection extends StatelessWidget {
  const ClientVanDependentsSection({
    required this.dependents,
    required this.van,
    super.key,
  });

  final List<ClientVanDependent> dependents;
  final ClientVan van;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final studentRows = studentRowsOfVan(l10n, van);

    return ClientVanGroupedSection(
      title: l10n.clientVansOnVanSection,
      rows: [
        for (final dependent in dependents)
          ClientVanMenuRow(
            leading: VanepInitialAvatar(
              name: dependent.name,
              seed: dependent.token,
              size: 38,
            ),
            title: dependent.name,
            onTap: switch (studentRows[dependent.token]) {
              final row? => () => openStudentDetail(
                context,
                title: row.detailTitle,
                caption: row.detailCaption,
                content: row.detail,
              ),
              null => null,
            },
          ),
      ],
    );
  }
}

Map<String, ContractStudentRow> studentRowsOfVan(
  AppLocalizations l10n,
  ClientVan van,
) {
  final contract = van.contract;
  if (contract == null) return const {};
  return {
    for (final row in contractStudentRows(
      l10n,
      contract,
      ContractViewer.client,
    ))
      row.dependentToken: row,
  };
}

class ClientVanRoutineSection extends StatelessWidget {
  const ClientVanRoutineSection({
    required this.onScheduleTapped,
    required this.onFeatureTapped,
    super.key,
  });

  final VoidCallback? onScheduleTapped;
  final ValueChanged<String> onFeatureTapped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ClientVanGroupedSection(
      title: l10n.clientVansRoutineSection,
      rows: [
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(icon: Icons.schedule_outlined),
          title: l10n.clientVansScheduleStopsTitle,
          onTap: onScheduleTapped,
        ),
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(icon: Icons.event_busy_outlined),
          title: l10n.clientVansReportAbsenceTitle,
          onTap: () => onFeatureTapped(l10n.clientVansReportAbsenceTitle),
        ),
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(
            icon: Icons.edit_location_alt_outlined,
          ),
          title: l10n.clientVansAdjustStopTitle,
          onTap: () => onFeatureTapped(l10n.clientVansAdjustStopTitle),
        ),
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(icon: Icons.history_rounded),
          title: l10n.clientVansTripHistoryTitle,
          onTap: () => onFeatureTapped(l10n.clientVansTripHistoryTitle),
        ),
      ],
    );
  }
}

class ClientVanContractSection extends StatelessWidget {
  const ClientVanContractSection({
    required this.onContractTapped,
    required this.onPaymentsTapped,
    super.key,
  });

  final VoidCallback? onContractTapped;
  final VoidCallback onPaymentsTapped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ClientVanGroupedSection(
      title: l10n.clientVansContractPaymentsSection,
      rows: [
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(icon: Icons.description_outlined),
          title: l10n.clientVansContractRowTitle,
          onTap: onContractTapped,
        ),
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(
            icon: Icons.receipt_long_outlined,
          ),
          title: l10n.clientVansPaymentsRowTitle,
          onTap: onPaymentsTapped,
        ),
      ],
    );
  }
}

class ClientVanSecuritySection extends StatelessWidget {
  const ClientVanSecuritySection({
    required this.van,
    required this.onDocumentsTapped,
    required this.onFeatureTapped,
    super.key,
  });

  final ClientVan van;
  final VoidCallback? onDocumentsTapped;
  final ValueChanged<String> onFeatureTapped;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final driverFirst = dependentFirstName(van.driver.name);

    return ClientVanGroupedSection(
      title: l10n.clientVansSecuritySection,
      rows: [
        // Documents are read through the contract, so a van without one
        // has nothing to show.
        if (onDocumentsTapped case final onTap?)
          ClientVanMenuRow(
            leading: const ClientVanIconLeading(
              icon: Icons.verified_user_outlined,
            ),
            title: l10n.clientVansDocumentsTitle,
            onTap: onTap,
          ),
        ClientVanMenuRow(
          leading: const ClientVanIconLeading(icon: Icons.star_outline_rounded),
          title: l10n.clientVansRateDriverTitle(driverFirst),
          onTap: () =>
              onFeatureTapped(l10n.clientVansRateDriverTitle(driverFirst)),
        ),
      ],
    );
  }
}

class ClientVanCancelContractLink extends StatelessWidget {
  const ClientVanCancelContractLink({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return VanepSecondaryButton(
      label: l10n.clientVansCancelContractTitle,
      icon: Icons.cancel_outlined,
      isDestructive: true,
      onPressed: onPressed,
    );
  }
}
