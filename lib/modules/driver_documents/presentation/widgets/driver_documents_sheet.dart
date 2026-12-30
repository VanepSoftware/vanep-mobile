import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_documents/domain/usecases/summarize_documents.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/cubit/driver_compliance_cubit.dart';
import 'package:vanep_mobile/modules/driver_documents/presentation/formatters/documents_summary_labels.dart';

enum DriverDocumentsGroup { personal, vans }

/// M0: the home's Documents entry, choosing personal or van documents.
Future<DriverDocumentsGroup?> showDriverDocumentsSheet(
  BuildContext context, {
  required DriverComplianceCubit compliance,
}) => showVanepSheet<DriverDocumentsGroup>(
  context: context,
  builder: (_) => BlocProvider<DriverComplianceCubit>.value(
    value: compliance,
    child: const DriverDocumentsSheet(),
  ),
);

class DriverDocumentsSheet extends StatelessWidget {
  const DriverDocumentsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final compliance = context.watch<DriverComplianceCubit>().state.compliance;
    void choose(DriverDocumentsGroup group) => Navigator.of(context).pop(group);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 16),
            Text(
              l10n.driverDocumentsSheetTitle,
              style: context.typography.sheetTitle,
            ),
            const SizedBox(height: 14),
            VanepMenuCard(
              items: [
                VanepMenuItem(
                  label: l10n.driverDocumentsSheetPersonal,
                  icon: Icons.badge_outlined,
                  warningSubtitle: documentsRowWarning(
                    l10n,
                    personalSummaryOf(compliance),
                  ),
                  onTap: () => choose(DriverDocumentsGroup.personal),
                ),
                VanepMenuItem(
                  label: l10n.driverDocumentsSheetVans,
                  icon: Icons.airport_shuttle_outlined,
                  warningSubtitle: documentsRowWarning(
                    l10n,
                    vehiclesSummaryOf(compliance),
                  ),
                  onTap: () => choose(DriverDocumentsGroup.vans),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
