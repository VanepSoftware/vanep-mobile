import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/domain/document_situation.dart';
import 'package:vanep_mobile/core/domain/schedule/clock_time.dart';
import 'package:vanep_mobile/core/domain/schedule/route_leg.dart';
import 'package:vanep_mobile/core/domain/weekday.dart';
import 'package:vanep_mobile/core/formatters/document_situation_label.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_installment_price.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/offer_eligibility.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/proposal_composer_setup.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/proposal_composer_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/formatters/driver_proposals_labels.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/proposal_blocked_sheet.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_van_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/proposal_composer_fields.dart';
import 'package:vanep_mobile/modules/driver_vans/domain/entities/driver_van.dart';
import 'package:vanep_mobile/modules/negotiations/domain/failures/negotiation_failure.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_adjustment_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_cancellation_policy.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/proposal_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/core/ui/vanep_schedule_editor.dart';

const proposalLatestEndWindow = Duration(days: 800);

class ProposalComposerActions {
  const ProposalComposerActions({
    required this.onRegisterVan,
    required this.onOpenPersonalAddress,
    required this.onOpenPersonalDocuments,
    required this.onOpenVanDocuments,
  });

  final Future<void> Function() onRegisterVan;
  final Future<void> Function() onOpenPersonalAddress;
  final Future<void> Function() onOpenPersonalDocuments;
  final Future<void> Function(DriverVan van) onOpenVanDocuments;
}

Future<void> openDocumentsOfBlockedSend(
  BuildContext context, {
  required ProposalComposerActions actions,
  required List<BlockedCredential> blocked,
}) async {
  final cubit = context.read<ProposalComposerCubit>();
  if (!await showProposalBlockedSheet(context, blocked)) return;
  final van = vanOfBlockedSend(blocked);
  if (van == null) {
    await actions.onOpenPersonalDocuments();
  } else {
    await actions.onOpenVanDocuments(van);
  }
  await cubit.refreshCompliance();
}

DriverVan? vanOfBlockedSend(List<BlockedCredential> blocked) {
  if (blocked.isEmpty) return null;
  if (blocked.any((credential) => credential.van == null)) return null;
  return blocked.first.van;
}

String? errorTextOf(
  AppLocalizations l10n,
  Set<ProposalDraftError> errors,
  List<ProposalDraftError> candidates,
) {
  for (final error in candidates) {
    if (errors.contains(error)) return proposalDraftErrorLabel(l10n, error);
  }
  return null;
}

class ProposalComposerPage extends StatelessWidget {
  const ProposalComposerPage({required this.actions, super.key});

  final ProposalComposerActions actions;

  void onStateChanged(BuildContext context, ProposalComposerState state) {
    final l10n = AppLocalizations.of(context)!;
    final failure = state.failure;
    final blocked = state.blockedCredentials;
    if (blocked != null) {
      openDocumentsOfBlockedSend(context, actions: actions, blocked: blocked);
    } else if (state.sentProposal != null) {
      VanepFeedback.showInfo(context, l10n.proposalComposerSent);
      Navigator.of(context).pop(ProposalComposerOutcome.sent);
    } else if (failure != null && state.isReady) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
      if (isNegotiationOutdated(failure)) {
        Navigator.of(context).pop(ProposalComposerOutcome.outdated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();

    return BlocConsumer<ProposalComposerCubit, ProposalComposerState>(
      listenWhen: (previous, current) =>
          current.sentProposal != previous.sentProposal ||
          current.failure != previous.failure ||
          current.blockedCredentials != previous.blockedCredentials,
      listener: onStateChanged,
      builder: (context, state) {
        final setup = state.setup;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.proposalComposerTitle,
            caption: setup == null
                ? null
                : formatClientAndChildren(l10n, setup.request),
          ),
          body: switch (state.status) {
            ProposalComposerStatus.ready when setup != null =>
              ProposalComposerBody(
                state: state,
                setup: setup,
                actions: actions,
              ),
            ProposalComposerStatus.loadFailed => VanepErrorView(
              message: l10n.proposalComposerLoadError,
              retryLabel: l10n.clientProposalsRetry,
              onRetry: cubit.load,
            ),
            _ => Center(
              child: CircularProgressIndicator(color: context.palette.action),
            ),
          },
          bottomNavigationBar: state.isReady
              ? ProposalComposerFooter(state: state)
              : null,
        );
      },
    );
  }
}

class ProposalComposerBody extends StatelessWidget {
  const ProposalComposerBody({
    required this.state,
    required this.setup,
    required this.actions,
    super.key,
  });

  final ProposalComposerState state;
  final ProposalComposerSetup setup;
  final ProposalComposerActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();
    final draft = setup.draft;
    final errors = state.visibleErrors;
    final names = {
      for (final item in setup.request.items)
        item.dependentToken: item.dependentFirstName,
    };
    final showsNames = draft.items.length > 1;
    final startsOn = draft.startsOn;

    final reviewIssues = setup.reviewIssues;
    final sendBlockers = setup.sendBlockers;
    final vanSwap = setup.vanSwap;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (vanSwap != null) ...[
          VanepNoticeBanner(
            icon: Icons.swap_horiz,
            message: l10n.proposalComposerVanSwapped(
              formatDriverVan(l10n, vanSwap.previous),
              documentSituationInSentence(
                l10n,
                vanSwap.reason.type,
                vanSwap.reason.situation,
              ),
              formatDriverVan(l10n, vanSwap.chosen),
            ),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (setup.lacksPersonalAddress) ...[
          VanepNoticeBanner(
            icon: Icons.home_outlined,
            title: l10n.proposalComposerAddressTitle,
            message: l10n.proposalComposerAddressMessage,
            onTapHint: l10n.proposalComposerAddressAction,
            onTap: () async {
              await actions.onOpenPersonalAddress();
              await cubit.refreshPersonalAddress();
            },
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (sendBlockers.isNotEmpty) ...[
          ComposerBlockedCard(
            blockers: sendBlockers,
            onTap: () async {
              final van = vanToResolve(sendBlockers);
              if (van == null) {
                await actions.onOpenPersonalDocuments();
              } else {
                await actions.onOpenVanDocuments(van);
              }
              await cubit.refreshCompliance();
            },
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        if (reviewIssues.isNotEmpty) ...[
          VanepNoticeBanner(
            icon: Icons.hourglass_top,
            title: reviewIssues.length == 1
                ? documentSituationLabel(
                    l10n,
                    reviewIssues.single.type,
                    DocumentSituation.inReview,
                  )
                : l10n.proposalComposerReviewMany,
            message: l10n.proposalComposerReviewMessage,
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        ComposerVanSection(
          setup: setup,
          onRegisterVan: () async {
            await actions.onRegisterVan();
            await cubit.refreshVans();
            await cubit.refreshCompliance();
          },
          onResolve: (van) async {
            await actions.onOpenVanDocuments(van);
            await cubit.refreshCompliance();
          },
        ),
        const SizedBox(height: detailSectionSpacing),
        DetailSection(
          title: l10n.proposalComposerValuesTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ComposerMoneyField(
                key: const ValueKey('total'),
                label: l10n.proposalComposerTotal,
                cents: draft.totalAmountCents,
                isRequired: true,
                errorText: errorTextOf(l10n, errors, const [
                  ProposalDraftError.totalBelowOneCentPerInstallment,
                ]),
                onChanged: cubit.changeTotalAmount,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: ComposerNumberField(
                      key: const ValueKey('installments'),
                      label: l10n.negotiationAdjustmentFieldInstallments,
                      value: draft.installments,
                      errorText: errorTextOf(l10n, errors, const [
                        ProposalDraftError.installmentsOutOfRange,
                      ]),
                      onChanged: cubit.changeInstallments,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ComposerNumberField(
                      key: const ValueKey('due-day'),
                      label: l10n.proposalComposerDueDay,
                      value: draft.dueDay,
                      errorText: errorTextOf(l10n, errors, const [
                        ProposalDraftError.dueDayOutOfRange,
                      ]),
                      onChanged: cubit.changeDueDay,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: detailSectionSpacing),
        DetailSection(
          title: l10n.proposalDetailPeriod,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ComposerDateField(
                key: const ValueKey('starts-on'),
                label: l10n.proposalComposerStartsOn,
                date: startsOn,
                firstDate: state.today,
                lastDate: state.today.add(proposalLatestEndWindow),
                errorText: errorTextOf(l10n, errors, const [
                  ProposalDraftError.startDateInPast,
                ]),
                onPicked: cubit.changeStartsOn,
              ),
              const SizedBox(height: 12),
              ComposerDateField(
                key: const ValueKey('ends-on'),
                label: l10n.proposalComposerEndsOn,
                date: draft.endsOn,
                firstDate: startsOn ?? state.today,
                lastDate: state.today.add(proposalLatestEndWindow),
                errorText: errorTextOf(l10n, errors, const [
                  ProposalDraftError.endNotAfterStart,
                  ProposalDraftError.periodTooLong,
                ]),
                onPicked: cubit.changeEndsOn,
              ),
            ],
          ),
        ),
        const SizedBox(height: detailSectionSpacing),
        for (final item in draft.items) ...[
          ComposerItemSchedule(
            item: item,
            studentName: names[item.dependentToken] ?? '',
            showsStudentName: showsNames,
            missingLegError: item.hasAnyLeg
                ? null
                : errorTextOf(l10n, errors, const [
                    ProposalDraftError.studentWithoutLeg,
                  ]),
            onToggled: (leg, day) =>
                cubit.toggleLeg(item.dependentToken, leg, day),
            onTimePicked: (day, leg, time) =>
                cubit.changeTime(item.dependentToken, day, leg, time),
            onApplyToEveryDay: (leg, time) =>
                cubit.applyTimeToEveryDay(item.dependentToken, leg, time),
          ),
          const SizedBox(height: detailSectionSpacing),
        ],
        ComposerConditionsSection(draft: draft),
        const SizedBox(height: detailSectionSpacing),
        ComposerValiditySection(draft: draft, errors: errors),
        const SizedBox(height: detailSectionSpacing),
        ComposerMessageField(message: draft.message),
      ],
    );
  }
}

class ComposerItemSchedule extends StatelessWidget {
  const ComposerItemSchedule({
    required this.item,
    required this.studentName,
    required this.showsStudentName,
    required this.missingLegError,
    required this.onToggled,
    required this.onTimePicked,
    required this.onApplyToEveryDay,
    super.key,
  });

  final ProposalDraftItem item;
  final String studentName;
  final bool showsStudentName;
  final String? missingLegError;
  final void Function(RouteLeg leg, Weekday day) onToggled;
  final void Function(Weekday day, RouteLeg leg, ClockTime time) onTimePicked;
  final void Function(RouteLeg leg, ClockTime time) onApplyToEveryDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepScheduleEditor(
      isAllowed: item.isRequested,
      isSelected: item.isEnabled,
      timeOf: item.timeOf,
      onToggled: onToggled,
      onTimePicked: onTimePicked,
      onApplyToEveryDay: onApplyToEveryDay,
      layoutBuilder: (days, times) {
        final daysBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.proposalComposerAsRequested,
              style: context.typography.cardSubtitle,
            ),
            const SizedBox(height: 8),
            days,
            if (missingLegError != null)
              ComposerFieldError(text: missingLegError!),
          ],
        );
        final timesBlock = times ?? const SizedBox.shrink();
        if (!showsStudentName) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetailSection(
                title: l10n.proposalDetailDaysTitle,
                child: daysBlock,
              ),
              const SizedBox(height: detailSectionSpacing),
              DetailSection(
                title: l10n.proposalDetailScheduleTitle,
                child: timesBlock,
              ),
            ],
          );
        }
        return DetailSection(
          title: studentName,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [daysBlock, const SizedBox(height: 12), timesBlock],
          ),
        );
      },
    );
  }
}

// The driver's own documents come first; only when none is left does the card
// lead to the van whose documents still block the sending.
DriverVan? vanToResolve(List<SendBlocker> blockers) {
  if (blockers.any((blocker) => blocker.van == null)) return null;
  return blockers.first.van;
}

String sendBlockersTitle(AppLocalizations l10n, List<SendBlocker> blockers) {
  final count = blockers.length;
  final situations = {for (final blocker in blockers) blocker.issue.situation};
  if (situations.length != 1) return l10n.proposalComposerBlockedMixed(count);
  return switch (situations.single) {
    DocumentSituation.expired => l10n.proposalComposerBlockedExpired(count),
    DocumentSituation.rejected => l10n.proposalComposerBlockedRejected(count),
    DocumentSituation.missing => l10n.proposalComposerBlockedMissing(count),
    DocumentSituation.inReview => l10n.proposalComposerBlockedMixed(count),
  };
}

class ComposerBlockedCard extends StatelessWidget {
  const ComposerBlockedCard({
    required this.blockers,
    required this.onTap,
    super.key,
  });

  final List<SendBlocker> blockers;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepNoticeBanner(
      icon: Icons.error,
      title: sendBlockersTitle(l10n, blockers),
      message: l10n.proposalComposerDriverBlockedMessage,
      onTap: onTap,
    );
  }
}

class ComposerVanSection extends StatelessWidget {
  const ComposerVanSection({
    required this.setup,
    required this.onRegisterVan,
    required this.onResolve,
    super.key,
  });

  final ProposalComposerSetup setup;
  final VoidCallback onRegisterVan;
  final void Function(DriverVan van) onResolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();
    if (setup.hasNoVan) {
      return DetailSection(
        title: l10n.proposalComposerVanTitle,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailNotice(
              icon: Icons.warning_amber_rounded,
              text: l10n.proposalComposerNoVan,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: ProposalLinkButton(
                label: l10n.proposalComposerRegisterVan,
                showsChevron: true,
                onPressed: onRegisterVan,
              ),
            ),
          ],
        ),
      );
    }
    final chosen = setup.chosenVan;
    final seats = setup.requestedShiftSeats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProposalsSectionTitle(title: l10n.proposalComposerVanTitle),
        ComposerVanSelect(
          setup: setup,
          onChoose: (van) => cubit.chooseVehicle(van.token),
          onResolve: onResolve,
          footer: chosen == null
              ? null
              : DriverVanSeatsStrip(capacity: chosen.capacity, seats: seats),
        ),
      ],
    );
  }
}

class ComposerVanSelect extends StatefulWidget {
  const ComposerVanSelect({
    required this.setup,
    required this.onChoose,
    required this.onResolve,
    this.footer,
    super.key,
  });

  final ProposalComposerSetup setup;
  final ValueChanged<DriverVan> onChoose;
  final ValueChanged<DriverVan> onResolve;

  // Drawn inside the select's border, below a thin line.
  final Widget? footer;

  @override
  State<ComposerVanSelect> createState() => ComposerVanSelectState();
}

class ComposerVanSelectState extends State<ComposerVanSelect> {
  final MenuController menu = MenuController();
  bool isOpen = false;

  void toggle() => menu.isOpen ? menu.close() : menu.open();

  void choose(DriverVan van) {
    menu.close();
    widget.onChoose(van);
  }

  void resolve(DriverVan van) {
    menu.close();
    widget.onResolve(van);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final palette = context.palette;
    final setup = widget.setup;
    final chosen = setup.chosenVan;
    return LayoutBuilder(
      builder: (context, constraints) => MenuAnchor(
        controller: menu,
        alignmentOffset: const Offset(0, 6),
        onOpen: () => setState(() => isOpen = true),
        onClose: () => setState(() => isOpen = false),
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(palette.card),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: WidgetStatePropertyAll(palette.shadow),
          elevation: const WidgetStatePropertyAll(8),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(VanepTheme.cardRadius),
              side: BorderSide(color: palette.cardBorder),
            ),
          ),
        ),
        menuChildren: [
          SizedBox(
            width: constraints.maxWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, van) in setup.vans.indexed) ...[
                  if (index > 0) Divider(height: 1, color: palette.divider),
                  ComposerVanOption(
                    van: van,
                    issues: setup.blockingIssuesOf(van),
                    isSelected: van.token == chosen?.token,
                    onChoose: () => choose(van),
                    onResolve: () => resolve(van),
                  ),
                ],
              ],
            ),
          ),
        ],
        builder: (context, controller, child) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: palette.card,
            borderRadius: BorderRadius.circular(10),
          ),
          // In the foreground so the footer does not paint over the border.
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isOpen ? palette.action : palette.inputBorder,
              width: isOpen ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                expanded: isOpen,
                child: InkWell(
                  onTap: toggle,
                  child: InputDecorator(
                    isFocused: isOpen,
                    decoration:
                        vanepInputDecoration(
                          context,
                          prefixIcon: Icons.airport_shuttle,
                          suffixIcon: Icon(
                            isOpen ? Icons.expand_less : Icons.expand_more,
                            color: palette.textSecondary,
                          ),
                        ).copyWith(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                        ),
                    child: Text(
                      chosen == null
                          ? l10n.proposalComposerChooseVan
                          : l10n.proposalComposerVanName(
                              chosen.model,
                              chosen.plate,
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.typography.fieldValue.copyWith(
                        color: chosen == null ? palette.textMuted : null,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.footer case final footer?) ...[
                Divider(height: 1, color: palette.inputBorder),
                footer,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ComposerVanOption extends StatelessWidget {
  const ComposerVanOption({
    required this.van,
    required this.issues,
    required this.isSelected,
    required this.onChoose,
    required this.onResolve,
    super.key,
  });

  final DriverVan van;
  final List<CredentialIssue> issues;
  final bool isSelected;
  final VoidCallback? onChoose;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isBlocked = issues.isNotEmpty;
    final iconColor = isBlocked
        ? context.palette.textMuted
        : isSelected
        ? context.palette.action
        : context.palette.textSecondary;
    return Semantics(
      inMutuallyExclusiveGroup: !isBlocked,
      checked: isBlocked ? null : isSelected,
      button: isBlocked,
      onTapHint: isBlocked ? l10n.proposalComposerVanResolve : null,
      child: Material(
        color: isSelected ? context.palette.actionSurface : Colors.transparent,
        child: InkWell(
          onTap: isBlocked ? onResolve : onChoose,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 62),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.airport_shuttle, size: 22, color: iconColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.proposalComposerVanName(van.model, van.plate),
                          style: context.typography.cardTitle.copyWith(
                            fontSize: 15,
                            color: isBlocked
                                ? context.palette.textMuted
                                : context.palette.textPrimary,
                          ),
                        ),
                        if (!isBlocked)
                          Text(
                            l10n.driverProfileVanCapacity(van.capacity),
                            style: context.typography.cardSubtitle.copyWith(
                              fontSize: 12,
                            ),
                          ),
                        for (final issue in issues)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error,
                                  size: 15,
                                  color: context.palette.dangerText,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    documentSituationLabel(
                                      l10n,
                                      issue.type,
                                      issue.situation,
                                    ),
                                    style: context.typography.cardSubtitle
                                        .copyWith(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: context.palette.dangerText,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (isBlocked)
                    Icon(
                      Icons.chevron_right,
                      size: 22,
                      color: context.palette.textMuted,
                    )
                  else if (isSelected)
                    Icon(Icons.check, size: 22, color: context.palette.action),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ComposerConditionsSection extends StatelessWidget {
  const ComposerConditionsSection({required this.draft, super.key});

  final ProposalDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();
    return DetailSection(
      title: l10n.proposalDetailConditionsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ComposerMoneyField(
            key: const ValueKey('enrollment-fee'),
            label: l10n.proposalDetailEnrollmentFee,
            hintText: l10n.proposalAdjustmentOptional,
            supportText: l10n.proposalComposerEnrollmentFeeSupport,
            cents: draft.enrollmentFeeCents,
            onChanged: cubit.changeEnrollmentFee,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.proposalDetailAdjustment,
            style: context.typography.fieldLabel,
          ),
          for (final policy in ProposalAdjustmentPolicy.values)
            ProposalChoiceOption(
              label: adjustmentPolicyLabel(l10n, policy),
              isSelected: draft.adjustmentPolicy == policy,
              onTap: () => cubit.changeAdjustmentPolicy(policy),
            ),
          const SizedBox(height: 12),
          Text(
            l10n.proposalDetailCancellation,
            style: context.typography.fieldLabel,
          ),
          for (final policy in ProposalCancellationPolicy.values)
            ProposalChoiceOption(
              label: cancellationPolicyLabel(l10n, policy),
              isSelected: draft.cancellationPolicy == policy,
              onTap: () => cubit.changeCancellationPolicy(policy),
            ),
        ],
      ),
    );
  }
}

class ComposerValiditySection extends StatelessWidget {
  const ComposerValiditySection({
    required this.draft,
    required this.errors,
    super.key,
  });

  final ProposalDraft draft;
  final Set<ProposalDraftError> errors;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();
    return DetailSection(
      title: l10n.proposalComposerValidityTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.proposalComposerValidityHint(proposalMaxValidDays),
            style: context.typography.cardSubtitle,
          ),
          const SizedBox(height: 12),
          ComposerNumberField(
            key: const ValueKey('valid-days'),
            label: l10n.proposalComposerValidDays,
            value: draft.validDays,
            errorText: errorTextOf(l10n, errors, const [
              ProposalDraftError.validDaysOutOfRange,
            ]),
            onChanged: cubit.changeValidDays,
          ),
        ],
      ),
    );
  }
}

class ComposerMessageField extends StatefulWidget {
  const ComposerMessageField({required this.message, super.key});

  final String message;

  @override
  State<ComposerMessageField> createState() => ComposerMessageFieldState();
}

class ComposerMessageFieldState extends State<ComposerMessageField> {
  late final controller = TextEditingController(text: widget.message);

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepTextField(
      label: l10n.proposalAdjustmentMessage,
      controller: controller,
      hintText: l10n.proposalAdjustmentOptional,
      maxLength: proposalMessageMaxLength,
      minLines: 3,
      maxLines: 6,
      onChanged: context.read<ProposalComposerCubit>().changeMessage,
    );
  }
}

class ProposalComposerFooter extends StatelessWidget {
  const ProposalComposerFooter({required this.state, super.key});

  final ProposalComposerState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<ProposalComposerCubit>();
    final preview = state.previewInstallmentCents;
    final installments = state.draft?.installments;
    final validDays = state.draft?.validDays ?? proposalMaxValidDays;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        decoration: BoxDecoration(
          color: context.palette.card,
          border: Border(top: BorderSide(color: context.palette.divider)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (preview != null && installments != null)
              Center(
                child: VanepInstallmentPrice(
                  amountCents: preview,
                  installments: installments,
                  amountStyle: context.typography.heading.copyWith(
                    fontSize: 20,
                  ),
                  countStyle: context.typography.cardSubtitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              l10n.proposalComposerFooter(
                isWithin(validDays, 1, proposalMaxValidDays)
                    ? validDays
                    : proposalMaxValidDays,
              ),
              textAlign: TextAlign.center,
              style: context.typography.cardSubtitle,
            ),
            const SizedBox(height: 8),
            VanepPrimaryButton(
              label: l10n.proposalComposerSend,
              isLoading: state.isSending,
              onPressed: state.canSend ? cubit.send : null,
            ),
          ],
        ),
      ),
    );
  }
}
