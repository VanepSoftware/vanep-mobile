import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/proposals_building_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';

class DetailDriverCard extends StatelessWidget {
  const DetailDriverCard({required this.request, super.key});

  final ClientServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rating = request.driverRating;

    return VanepCard(
      child: ProposalDriverHeader(
        request: request,
        showVerified: true,
        subtitle: rating == null ? null : formatProposalRating(l10n, rating),
        subtitleLeading: rating != null
            ? const Icon(
                Icons.star_rounded,
                size: 15,
                color: VanepColors.ratingStar,
              )
            : null,
      ),
    );
  }
}

class DetailStudentsSection extends StatelessWidget {
  const DetailStudentsSection({required this.request, super.key});

  final ClientServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepStudentsSection(
      title: l10n.proposalDetailStudentsTitle(request.items.length),
      items: [
        for (final item in request.items)
          studentMenuItem(
            name: item.dependentName,
            seed: item.dependentToken,
            subtitle: item.schoolName,
          ),
      ],
    );
  }
}
