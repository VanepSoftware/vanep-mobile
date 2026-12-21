import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

class DriverRequestHeaderCard extends StatelessWidget {
  const DriverRequestHeaderCard({
    required this.request,
    this.status,
    this.expiry,
    super.key,
  });

  final DriverServiceRequest request;
  final String? status;
  final String? expiry;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final expiry = this.expiry;
    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (status != null) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    status.toUpperCase(),
                    style: context.typography.overline.copyWith(
                      color: context.palette.action,
                    ),
                  ),
                ),
                if (expiry != null)
                  Text(
                    expiry,
                    style: context.typography.cardSubtitle.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              VanepPersonAvatar(name: request.clientFirstName),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  request.clientFirstName,
                  style: context.typography.cardTitle,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DriverStudentsSection extends StatelessWidget {
  const DriverStudentsSection({required this.request, super.key});

  final DriverServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepStudentsSection(
      title: l10n.proposalDetailStudentsTitle(request.items.length),
      items: [
        for (final item in request.items)
          studentMenuItem(
            name: item.dependentFirstName,
            seed: item.dependentToken,
            subtitle: studentAgeLabel(l10n, item.dependentAge),
            onTap: () => openStudentDetail(
              context,
              title: item.dependentFirstName,
              caption: l10n.studentDetailRequestFrom(request.clientFirstName),
              content: driverRequestStudentContent(l10n, item),
            ),
          ),
      ],
    );
  }
}

class DriverRequestStartSection extends StatelessWidget {
  const DriverRequestStartSection({required this.request, super.key});

  final DriverServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return DetailSection(
      title: l10n.requestStartTitle,
      child: DetailInfoRow(
        label: l10n.driverRequestStartsFrom,
        values: [formatCalendarDate(l10n, request.desiredStartDate)],
      ),
    );
  }
}
