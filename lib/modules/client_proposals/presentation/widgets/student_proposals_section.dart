import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_section.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/student_proposals_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/other_proposals_section.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

const studentProposalsTopSpacing = 20.0;

class StudentProposalsSection extends StatelessWidget {
  const StudentProposalsSection({
    required this.onOpen,
    this.clock = DateTime.now,
    super.key,
  });

  final ValueChanged<ClientServiceRequest> onOpen;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<StudentProposalsCubit>();
    return BlocBuilder<StudentProposalsCubit, List<ClientServiceRequest>>(
      builder: (context, requests) {
        if (requests.isEmpty) return const SizedBox.shrink();
        final studentNames = {
          for (final request in requests)
            for (final item in request.items.where(cubit.isOfStudents))
              item.dependentToken: item.dependentName,
        };
        return Padding(
          padding: const EdgeInsets.only(top: studentProposalsTopSpacing),
          child: VanepSection(
            title: l10n.studentOtherProposals(
              joinFirstNames(l10n, studentNames.values),
              studentNames.length,
              l10n.proposalsCount(requests.length),
            ),
            child: OtherProposalsCard(
              requests: requests,
              now: clock(),
              onOpen: onOpen,
            ),
          ),
        );
      },
    );
  }
}
