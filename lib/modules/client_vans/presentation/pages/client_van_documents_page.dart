import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/contract_credentials.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/contract_credentials_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_sections.dart';

Future<void> openClientVanDocuments(
  BuildContext context, {
  required ClientVan van,
  required String contractToken,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ContractCredentialsCubit>(
        create: (_) =>
            getIt<ContractCredentialsCubit>(param1: contractToken)..load(),
        child: ClientVanDocumentsPage(van: van),
      ),
    ),
  );
}

/// What the Vanep checked about the driver and the van of the contract.
class ClientVanDocumentsPage extends StatelessWidget {
  const ClientVanDocumentsPage({required this.van, super.key});

  final ClientVan van;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final vehicleName = van.vehicle?.displayName.trim() ?? '';

    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: l10n.clientVansDocumentsTitle,
        caption: [
          van.driver.name,
          if (vehicleName.isNotEmpty) vehicleName,
        ].join(' · '),
      ),
      body: BlocBuilder<ContractCredentialsCubit, ContractCredentialsState>(
        builder: (context, state) {
          final credentials = state.credentials;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              ...switch (state.status) {
                ContractCredentialsStatus.loading => [
                  Center(
                    child: CircularProgressIndicator(
                      color: context.palette.action,
                    ),
                  ),
                ],
                ContractCredentialsStatus.loadFailed => [
                  VanepErrorView(
                    message: l10n.clientVanCredentialsLoadError,
                    retryLabel: l10n.clientVansRetry,
                    onRetry: context.read<ContractCredentialsCubit>().load,
                  ),
                ],
                ContractCredentialsStatus.loaded => [
                  _CredentialsSection(
                    title: l10n.clientVanCredentialsDriverSection,
                    statuses: credentials?.driverRequirements ?? const [],
                  ),
                  const SizedBox(height: 20),
                  _CredentialsSection(
                    title: l10n.clientVanCredentialsVehicleSection,
                    statuses: credentials?.vehicleRequirements ?? const [],
                  ),
                ],
              },
            ],
          );
        },
      ),
    );
  }
}

class _CredentialsSection extends StatelessWidget {
  const _CredentialsSection({required this.title, required this.statuses});

  final String title;
  final List<CredentialStatus> statuses;

  @override
  Widget build(BuildContext context) {
    if (statuses.isEmpty) return const SizedBox.shrink();
    return ClientVanGroupedSection(
      title: title,
      rows: [for (final status in statuses) _CredentialRow(status: status)],
    );
  }
}

class _CredentialRow extends StatelessWidget {
  const _CredentialRow({required this.status});

  final CredentialStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final (icon, color, label) = switch (status.state) {
      CredentialState.valid => (
        Icons.check_circle_rounded,
        palette.success,
        l10n.clientVanCredentialValid,
      ),
      CredentialState.expired => (
        Icons.error_rounded,
        palette.danger,
        l10n.clientVanCredentialExpired,
      ),
      CredentialState.missing => (
        Icons.help_outline_rounded,
        palette.textSecondary,
        l10n.clientVanCredentialMissing,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ClientVanIconLeading(icon: credentialIcon(status.requirement)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  credentialLabel(l10n, status.requirement),
                  style: context.typography.cardTitle.copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(icon, size: 14, color: color),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        label,
                        style: context.typography.cardSubtitle.copyWith(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String credentialLabel(
  AppLocalizations l10n,
  CredentialRequirement requirement,
) {
  return switch (requirement) {
    CredentialRequirement.driverLicense =>
      l10n.clientVanCredentialDriverLicense,
    CredentialRequirement.schoolDriverCourse =>
      l10n.clientVanCredentialSchoolDriverCourse,
    CredentialRequirement.criminalRecord =>
      l10n.clientVanCredentialCriminalRecord,
    CredentialRequirement.vehicleRegistration =>
      l10n.clientVanCredentialVehicleRegistration,
    CredentialRequirement.vehicleInspection =>
      l10n.clientVanCredentialVehicleInspection,
    CredentialRequirement.schoolVehicleAuthorization =>
      l10n.clientVanCredentialSchoolVehicleAuthorization,
    CredentialRequirement.municipalAuthorization =>
      l10n.clientVanCredentialMunicipalAuthorization,
  };
}

IconData credentialIcon(CredentialRequirement requirement) {
  return switch (requirement) {
    CredentialRequirement.driverLicense => Icons.badge_outlined,
    CredentialRequirement.schoolDriverCourse => Icons.school_outlined,
    CredentialRequirement.criminalRecord => Icons.gavel_outlined,
    CredentialRequirement.vehicleRegistration => Icons.description_outlined,
    CredentialRequirement.vehicleInspection => Icons.build_outlined,
    CredentialRequirement.schoolVehicleAuthorization => Icons.verified_outlined,
    CredentialRequirement.municipalAuthorization =>
      Icons.account_balance_outlined,
  };
}
