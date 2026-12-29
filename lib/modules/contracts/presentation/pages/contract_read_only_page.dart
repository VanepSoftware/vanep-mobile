import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_viewer.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_state.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_page_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_term_view.dart';
import 'package:vanep_mobile/modules/contracts/presentation/pages/contract_detail_page.dart';

// The whole contract, a link away from a page that only celebrates it.
class ContractReadOnlyPage extends StatelessWidget {
  const ContractReadOnlyPage({
    required this.viewer,
    required this.onExit,
    super.key,
  });

  final ContractViewer viewer;
  final ContractExitCallback onExit;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ContractDetailCubit, ContractDetailState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == ContractDetailStatus.unavailable) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final contract = state.contract;
        if (contract == null) {
          return ContractStatusScaffold(status: state.status);
        }
        final view = readOnlyPageViewOf(
          ContractPageInput(
            l10n: AppLocalizations.of(context)!,
            contract: contract,
            summary: state.summary,
            viewer: viewer,
            now: DateTime.now(),
          ),
        );
        return ContractPageScaffold(
          view: view,
          onAction: (action) => onExit(action, contract, state.summary),
        );
      },
    );
  }
}
