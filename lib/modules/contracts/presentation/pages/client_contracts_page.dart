import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contracts_overview_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_group_page.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contracts_overview_widgets.dart';

class ClientContractsPage extends StatelessWidget {
  const ClientContractsPage({
    required this.onOpenContract,
    required this.onOpenGroup,
    required this.onSeeProposals,
    super.key,
  });

  final OpenContractCallback onOpenContract;
  final OpenContractGroupCallback onOpenGroup;
  final VoidCallback onSeeProposals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: l10n.contractListTitle),
      body: RefreshIndicator(
        onRefresh: context.read<ContractsOverviewCubit>().load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            ContractsOverviewSection(
              viewer: ContractViewer.client,
              onOpenContract: onOpenContract,
              onOpenGroup: onOpenGroup,
              onSeeProposals: onSeeProposals,
            ),
          ],
        ),
      ),
    );
  }
}
