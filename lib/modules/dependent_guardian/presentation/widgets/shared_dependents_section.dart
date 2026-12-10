import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/cubit/shared_dependents_cubit.dart';
import 'package:vanep_mobile/modules/dependent_guardian/presentation/pages/shared_dependent_page.dart';
import 'package:vanep_mobile/modules/dependents/presentation/widgets/dependents_list_card.dart';

/// Children other parents share with the caller; renders nothing when none.
class SharedDependentsSection extends StatelessWidget {
  const SharedDependentsSection({super.key});

  @override
  Widget build(BuildContext context) {
    // Hosts that never register the guardian module simply show no section.
    if (!getIt.isRegistered<SharedDependentsCubit>()) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      create: (_) => getIt<SharedDependentsCubit>()..load(),
      child: BlocBuilder<SharedDependentsCubit, SharedDependentsState>(
        builder: (context, state) {
          if (state.items.isEmpty) return const SizedBox.shrink();
          final l10n = AppLocalizations.of(context)!;
          final cubit = context.read<SharedDependentsCubit>();
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: VanepSection(
              title: l10n.sharedDependentsTitle,
              child: DependentsListCard(
                rows: [
                  for (final shared in state.items)
                    DependentListRow(
                      dependent: shared.dependent,
                      isIncomplete: false,
                      onTap: () async {
                        await openSharedDependent(context, shared);
                        await cubit.load();
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
