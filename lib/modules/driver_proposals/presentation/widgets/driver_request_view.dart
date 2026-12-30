import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/student_detail_labels.dart';
import 'package:vanep_mobile/core/ui/vanep_empty_state.dart';
import 'package:vanep_mobile/core/ui/vanep_illustration.dart';
import 'package:vanep_mobile/core/ui/vanep_info_card.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_section.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/van_option.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_card.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_van_selector.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/student_detail_contents.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';

// A request the driver did not answer yet.
class DriverRequestView extends StatelessWidget {
  const DriverRequestView({
    required this.request,
    required this.onDecline,
    this.vans,
    this.chosenVan,
    this.onChooseVan,
    this.onResolveVan,
    super.key,
  });

  final DriverServiceRequest request;

  // Null when they could not be read: the driver chooses in the proposal.
  final List<VanOption>? vans;
  final VanOption? chosenVan;
  final ValueChanged<DriverVan>? onChooseVan;
  final ValueChanged<DriverVan>? onResolveVan;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notes = request.notes?.trim() ?? '';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (vans case final vans?) ...[
          DriverVanSelector(
            options: vans,
            chosen: chosenVan,
            confirmsSeats: true,
            onChoose: (van) => onChooseVan?.call(van),
            onResolve: (van) => onResolveVan?.call(van),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        DriverSection(
          title: l10n.proposalDetailStudentsTitle(request.items.length),
          child: VanepMenuCard(
            items: driverRequestStudentItems(context, request),
          ),
        ),
        const SizedBox(height: detailSectionSpacing),
        DriverSection(
          title: l10n.driverRequestDetailsTitle,
          child: DriverRequestInfoCard(request: request),
        ),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: detailSectionSpacing),
          DetailTextSection(title: l10n.driverRequestNotes, text: notes),
        ],
        const SizedBox(height: detailSectionSpacing),
        VanepSecondaryButton(
          label: l10n.driverRequestDeclineTitle,
          isDestructive: true,
          onPressed: onDecline,
        ),
      ],
    );
  }
}

List<VanepMenuItem> driverRequestStudentItems(
  BuildContext context,
  DriverServiceRequest request,
) {
  final l10n = AppLocalizations.of(context)!;
  return [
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
  ];
}

class DriverRequestInfoCard extends StatelessWidget {
  const DriverRequestInfoCard({required this.request, super.key});

  final DriverServiceRequest request;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final schools = findRequestSchools(request);
    final pickups = findPickupNeighborhoods(request);
    return VanepInfoCard(
      items: [
        VanepInfoItem(
          icon: Icons.person_outline,
          label: l10n.driverRequestGuardian,
          value: request.clientFirstName,
        ),
        if (schools.isNotEmpty)
          VanepInfoItem(
            icon: Icons.school_outlined,
            label: l10n.studentDetailSchoolTitle,
            value: schools.join('\n'),
          ),
        if (pickups.isNotEmpty)
          VanepInfoItem(
            icon: Icons.location_on_outlined,
            label: l10n.studentDetailPickupTitle,
            value: pickups.join('\n'),
          ),
        VanepInfoItem(
          icon: Icons.event_outlined,
          label: l10n.requestStartTitle,
          value: formatDayAndShortMonth(l10n, request.desiredStartDate),
        ),
      ],
    );
  }
}

class DriverRequestFooter extends StatelessWidget {
  const DriverRequestFooter({
    required this.answerBy,
    required this.onComposeProposal,
    super.key,
  });

  final DateTime answerBy;
  final VoidCallback onComposeProposal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.schedule,
                size: 18,
                color: context.palette.textSecondary,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  formatAnswerDeadline(l10n, answerBy),
                  style: context.typography.ratingLabel.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          VanepPrimaryButton(
            label: l10n.driverRequestComposeProposal,
            leadingIcon: Icons.request_quote_outlined,
            onPressed: onComposeProposal,
          ),
        ],
      ),
    );
  }
}

class DriverRequestWithoutVanView extends StatelessWidget {
  const DriverRequestWithoutVanView({
    required this.request,
    required this.now,
    required this.onRegisterVan,
    required this.onDecline,
    super.key,
  });

  final DriverServiceRequest request;
  final DateTime now;
  final VoidCallback onRegisterVan;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        VanepEmptyState(
          illustration: VanepIllustrationAsset.vanUnregistered,
          title: l10n.driverNoVanTitle,
          text: l10n.driverRequestNoVanMessage,
          actionLabel: l10n.driverNoVanAction,
          actionIcon: Icons.add,
          onAction: onRegisterVan,
        ),
        const SizedBox(height: 24),
        DriverSection(
          title: l10n.driverRequestDetailsTitle,
          child: VanepMenuCard(
            items: [
              driverNegotiationMenuItem(
                l10n,
                request: request,
                subtitle:
                    findRequestSchools(request).firstOrNull ??
                    request.clientFirstName,
                status: formatDaysLeft(l10n, request.expiresAt, now),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DriverRequestReadPage(
                      request: request,
                      onDecline: onDecline,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// The request of a driver who still has no van to answer it with.
class DriverRequestReadPage extends StatelessWidget {
  const DriverRequestReadPage({
    required this.request,
    required this.onDecline,
    super.key,
  });

  final DriverServiceRequest request;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: l10n.driverRequestDetailsTitle,
        caption: formatRequestChildrenFirstNames(l10n, request),
      ),
      body: DriverRequestView(
        request: request,
        // Back first: the page behind shows what declining leads to.
        onDecline: () {
          Navigator.of(context).pop();
          onDecline();
        },
      ),
    );
  }
}
