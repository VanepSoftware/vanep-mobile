import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/proposal.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';

Future<void> openProposalStudent(
  BuildContext context, {
  required Proposal proposal,
  required ProposalItem item,
  required String counterpartName,
  required bool isDriver,
}) {
  final l10n = AppLocalizations.of(context)!;
  final content = isDriver
      ? driverProposalStudentContent(l10n, proposal, item)
      : clientProposalStudentContent(l10n, proposal, item);
  return openStudentDetail(
    context,
    title: firstNameOf(content.name),
    caption: isDriver
        ? l10n.studentDetailProposalFor(counterpartName)
        : l10n.studentDetailProposalFrom(counterpartName),
    content: content,
  );
}

class ProposalStudentsSection extends StatelessWidget {
  const ProposalStudentsSection({
    required this.proposal,
    required this.counterpartName,
    required this.isDriver,
    super.key,
  });

  final Proposal proposal;
  final String counterpartName;
  final bool isDriver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepStudentsSection(
      title: l10n.proposalDetailStudentsTitle(proposal.items.length),
      items: [
        for (final item in proposal.items)
          studentMenuItem(
            name: isDriver
                ? item.dependentFirstName
                : proposalStudentName(item),
            seed: item.dependentToken,
            subtitle: isDriver
                ? studentAgeLabel(l10n, item.dependentAge)
                : null,
            onTap: () => openProposalStudent(
              context,
              proposal: proposal,
              item: item,
              counterpartName: counterpartName,
              isDriver: isDriver,
            ),
          ),
      ],
    );
  }
}
