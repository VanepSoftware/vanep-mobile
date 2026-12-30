import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/core/formatters/calendar_date_formatter.dart';
import 'package:vanep_mobile/core/formatters/names_formatter.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_chip.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_load_failed_view.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_initial_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_student_detail.dart';
import 'package:vanep_mobile/core/ui/vanep_text_field.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/client_proposals.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_cubit.dart';
import 'package:vanep_mobile/modules/client_proposals/domain/value_objects/quote_request_setup.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/cubit/quote_request_state.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/client_proposals_labels.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/formatters/quote_student_content.dart';
import 'package:vanep_mobile/modules/client_proposals/presentation/widgets/detail_skeleton.dart';
import 'package:vanep_mobile/modules/contract_readiness/domain/entities/contract_readiness.dart';
import 'package:vanep_mobile/modules/dependents/domain/entities/dependent.dart';
import 'package:vanep_mobile/modules/drivers/domain/entities/driver_profile.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/service_request_draft.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/negotiation_blocks.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const quoteStartDateWindow = Duration(days: 366);

const clientGapOrder = [
  ContractReadinessField.phone,
  ContractReadinessField.address,
  ContractReadinessField.document,
];

class QuoteRequestActions {
  const QuoteRequestActions({
    required this.onCompleteStudent,
    required this.onCompleteClientField,
    required this.onSent,
    required this.onOpenNegotiation,
  });

  final Future<void> Function(
    Dependent dependent,
    Set<ContractReadinessField> gaps,
  )
  onCompleteStudent;
  final Future<void> Function(ContractReadinessField field)
  onCompleteClientField;
  final void Function(ClientServiceRequest request) onSent;
  final void Function(ClientServiceRequest request) onOpenNegotiation;
}

String clientGapLabel(AppLocalizations l10n, ContractReadinessField field) {
  return switch (field) {
    ContractReadinessField.phone => l10n.quoteRequestGapPhone,
    ContractReadinessField.address => l10n.quoteRequestGapAddress,
    _ => l10n.quoteRequestGapDocument,
  };
}

bool canCompleteClientField(ContractReadinessField field) {
  return field == ContractReadinessField.phone ||
      field == ContractReadinessField.address;
}

Future<void> completeAndRefresh(
  BuildContext context,
  Future<void> Function() complete,
) async {
  final cubit = context.read<QuoteRequestCubit>();
  await complete();
  await cubit.refreshReadiness();
}

class QuoteRequestPage extends StatelessWidget {
  const QuoteRequestPage({required this.actions, super.key});

  final QuoteRequestActions actions;

  void onStateChanged(BuildContext context, QuoteRequestState state) {
    final l10n = AppLocalizations.of(context)!;
    final sent = state.sentRequest;
    final failure = state.failure;
    if (sent != null) {
      actions.onSent(sent);
    } else if (failure != null && state.existingNegotiation == null) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<QuoteRequestCubit>();

    return BlocConsumer<QuoteRequestCubit, QuoteRequestState>(
      listenWhen: (previous, current) =>
          current.sentRequest != previous.sentRequest ||
          current.failure != previous.failure,
      listener: onStateChanged,
      builder: (context, state) {
        final driver = state.driver;
        final draft = state.draft;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(title: l10n.quoteRequestTitle),
          body: switch (state.status) {
            QuoteRequestStatus.ready when driver != null && draft != null =>
              QuoteRequestBody(
                state: state,
                driver: driver,
                draft: draft,
                actions: actions,
              ),
            QuoteRequestStatus.loadFailed => VanepLoadFailedView(
              onRetry: cubit.load,
            ),
            _ => const DetailSkeleton(sectionHeights: [120, 52, 76]),
          },
          bottomNavigationBar: state.status == QuoteRequestStatus.ready
              ? QuoteRequestFooter(state: state, actions: actions)
              : null,
        );
      },
    );
  }
}

class QuoteRequestBody extends StatelessWidget {
  const QuoteRequestBody({
    required this.state,
    required this.driver,
    required this.draft,
    required this.actions,
    super.key,
  });

  final QuoteRequestState state;
  final DriverProfile driver;
  final ServiceRequestDraft draft;
  final QuoteRequestActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        QuoteDriverHeader(driver: driver),
        const SizedBox(height: detailSectionSpacing),
        DetailSection(
          title: l10n.quoteRequestStudentsTitle,
          child: state.students.isEmpty
              ? Text(
                  l10n.quoteRequestNoStudents,
                  style: context.typography.cardSubtitle,
                )
              : Column(
                  children: [
                    for (final student in state.orderedStudents)
                      QuoteStudentOption(
                        student: student,
                        startDate: draft.desiredStartDate,
                        isSelected: draft.isSelected(student.dependent.token),
                        showsCheckboxColumn: state.students.any(
                          (student) =>
                              student.isAvailable(draft.desiredStartDate),
                        ),
                        onOpen: () => openQuoteStudent(
                          context,
                          student: student,
                          driverName: driver.name,
                        ),
                        onComplete: () => completeAndRefresh(
                          context,
                          () => actions.onCompleteStudent(
                            student.dependent,
                            student.gaps,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: detailSectionSpacing),
        QuoteStartDateField(date: draft.desiredStartDate, today: state.today!),
        const SizedBox(height: detailSectionSpacing),
        QuoteNotesField(notes: draft.notes),
      ],
    );
  }
}

class QuoteDriverHeader extends StatelessWidget {
  const QuoteDriverHeader({required this.driver, super.key});

  final DriverProfile driver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rating = driver.rating;
    // With large text the chip would squeeze the name.
    final hasLargeText = MediaQuery.textScalerOf(context).scale(1) > 1.1;
    final availability = driver.available
        ? VanepChip(
            label: l10n.findVanSpotsAvailable,
            background: context.palette.successSurface,
            foreground: context.palette.success,
          )
        : null;

    return VanepCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProposalPersonHeader(
            avatar: VanepPersonAvatar(name: driver.name),
            name: driver.name,
            nameTrailing: driver.verified
                ? Icon(Icons.verified, size: 16, color: context.palette.action)
                : null,
            subtitle: rating == null
                ? null
                : formatProposalRating(l10n, rating),
            subtitleLeading: rating == null
                ? null
                : const Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: VanepColors.ratingStar,
                  ),
            trailing: hasLargeText ? null : availability,
          ),
          if (hasLargeText && availability != null) ...[
            const SizedBox(height: 10),
            Align(alignment: Alignment.centerLeft, child: availability),
          ],
          if (!driver.available) ...[
            const SizedBox(height: 10),
            DetailNotice(text: l10n.quoteRequestDriverUnavailable),
          ],
        ],
      ),
    );
  }
}

class QuoteStudentOption extends StatelessWidget {
  const QuoteStudentOption({
    required this.student,
    required this.startDate,
    required this.isSelected,
    required this.showsCheckboxColumn,
    required this.onOpen,
    required this.onComplete,
    super.key,
  });

  final QuoteStudent student;
  final DateTime? startDate;
  final bool isSelected;

  // Without any student to choose there is no checkbox to align with.
  final bool showsCheckboxColumn;
  final VoidCallback onOpen;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<QuoteRequestCubit>();
    final dependent = student.dependent;
    final isReady = student.isReady;
    final isAvailable = student.isAvailable(startDate);
    final onToggle = isAvailable
        ? () => cubit.toggleStudent(dependent.token)
        : null;
    final onTap = switch ((isReady, isAvailable, isSelected)) {
      (false, _, _) => onComplete,
      (true, false, _) => null,
      (true, true, true) => onOpen,
      (true, true, false) => onToggle,
    };
    final showsChevron = !isReady || isSelected;

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Row(
          children: [
            // An unavailable student keeps the column, so names stay aligned.
            if (onToggle == null)
              SizedBox(
                width: showsCheckboxColumn ? kMinInteractiveDimension : 0,
              )
            else
              Semantics(
                checked: isSelected,
                label: dependent.name,
                onTap: onToggle,
                child: ExcludeSemantics(
                  child: Checkbox(
                    value: isSelected,
                    onChanged: (_) => onToggle(),
                  ),
                ),
              ),
            VanepInitialAvatar(name: dependent.name, seed: dependent.token),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dependent.name,
                    style: context.typography.cardTitle.copyWith(
                      color: isAvailable
                          ? context.palette.textPrimary
                          : context.palette.textMuted,
                    ),
                  ),
                  if (!isReady) ...[
                    const SizedBox(height: 3),
                    VanepMenuWarningSubtitle(text: l10n.quoteRequestIncomplete),
                  ] else if (!isAvailable) ...[
                    const SizedBox(height: 3),
                    VanepMenuIconSubtitle(
                      text: l10n.quoteRequestContracted,
                      icon: Icons.event_busy_outlined,
                      color: context.palette.textSecondary,
                    ),
                  ],
                ],
              ),
            ),
            if (showsChevron)
              Icon(Icons.chevron_right, color: context.palette.textMuted),
          ],
        ),
      ),
    );
  }
}

Future<void> openQuoteStudent(
  BuildContext context, {
  required QuoteStudent student,
  required String driverName,
}) {
  final l10n = AppLocalizations.of(context)!;
  final cubit = context.read<QuoteRequestCubit>();
  final token = student.dependent.token;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: VanepStudentDetailPage(
          title: firstNameOf(student.dependent.name),
          caption: l10n.studentDetailRequestTo(driverName),
          body: BlocBuilder<QuoteRequestCubit, QuoteRequestState>(
            builder: (context, state) {
              final item = state.draft?.itemOf(token);
              final current = state.studentWithToken(token) ?? student;
              return VanepStudentDetailBody(
                content: quoteStudentContent(
                  l10n,
                  current,
                  item,
                  state.startDate,
                ),
                onLegToggled: (weekday, leg) =>
                    cubit.toggleLeg(token, weekday, leg),
              );
            },
          ),
          bottomBar: SafeArea(
            minimum: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Builder(
              builder: (context) => VanepPrimaryButton(
                label: l10n.studentDetailDone,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class QuoteStartDateField extends StatefulWidget {
  const QuoteStartDateField({
    required this.date,
    required this.today,
    super.key,
  });

  final DateTime? date;
  final DateTime today;

  @override
  State<QuoteStartDateField> createState() => QuoteStartDateFieldState();
}

class QuoteStartDateFieldState extends State<QuoteStartDateField> {
  final controller = TextEditingController();

  void showDate() {
    final date = widget.date;
    controller.text = date == null
        ? ''
        : formatNumericDate(AppLocalizations.of(context)!, date);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    showDate();
  }

  @override
  void didUpdateWidget(QuoteStartDateField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date) showDate();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final cubit = context.read<QuoteRequestCubit>();
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.date ?? widget.today,
      firstDate: widget.today,
      lastDate: widget.today.add(quoteStartDateWindow),
    );
    if (picked != null) cubit.changeStartDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return VanepTextField(
      label: l10n.proposalDetailDesiredStart,
      controller: controller,
      isRequired: true,
      readOnly: true,
      onTap: pickDate,
      onChanged: (_) {},
      suffix: const Icon(Icons.calendar_today_outlined),
    );
  }
}

class QuoteNotesField extends StatefulWidget {
  const QuoteNotesField({required this.notes, super.key});

  final String notes;

  @override
  State<QuoteNotesField> createState() => QuoteNotesFieldState();
}

class QuoteNotesFieldState extends State<QuoteNotesField> {
  late final controller = TextEditingController(text: widget.notes);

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
      labelTrailing: Text(
        l10n.quoteRequestOptionalBadge,
        style: context.typography.cardSubtitle,
      ),
      controller: controller,
      hintText: l10n.quoteRequestNotesHint,
      maxLength: serviceRequestNotesMaxLength,
      minLines: 3,
      maxLines: 6,
      onChanged: context.read<QuoteRequestCubit>().changeNotes,
    );
  }
}

class QuoteRequestFooter extends StatelessWidget {
  const QuoteRequestFooter({
    required this.state,
    required this.actions,
    super.key,
  });

  final QuoteRequestState state;
  final QuoteRequestActions actions;

  String footerNote(AppLocalizations l10n) {
    if (state.hasReachedLimit) {
      return l10n.quoteRequestLimitReached(openRequestsLimit);
    }
    if (state.areAllStudentsContracted) {
      return l10n.quoteRequestAllContracted(
        joinFirstNames(l10n, [
          for (final student in state.orderedStudents) student.dependent.name,
        ]),
      );
    }
    return l10n.quoteRequestOpenCountFooter(state.openCount, openRequestsLimit);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<QuoteRequestCubit>();
    final existing = state.existingNegotiation;
    final clientGaps = [
      for (final field in clientGapOrder)
        if (state.clientGaps.contains(field)) field,
    ];

    return VanepBottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (existing != null) ...[
            DetailNotice(text: l10n.quoteRequestAlreadyOpen),
            Align(
              alignment: Alignment.centerLeft,
              child: ProposalLinkButton(
                label: l10n.quoteRequestSeeNegotiation,
                showsChevron: true,
                onPressed: () => actions.onOpenNegotiation(existing),
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (clientGaps.isNotEmpty) ...[
            DetailNotice(
              icon: Icons.warning_amber_rounded,
              text: l10n.quoteRequestClientGapsTitle,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Wrap(
                spacing: 20,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final field in clientGaps)
                    canCompleteClientField(field)
                        ? ProposalLinkButton(
                            label: clientGapLabel(l10n, field),
                            onPressed: () => completeAndRefresh(
                              context,
                              () => actions.onCompleteClientField(field),
                            ),
                          )
                        : Text(
                            clientGapLabel(l10n, field),
                            style: context.typography.cardSubtitle.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                ],
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            footerNote(l10n),
            textAlign: TextAlign.center,
            style: context.typography.cardSubtitle.copyWith(
              color: state.hasReachedLimit
                  ? context.palette.warning
                  : context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          VanepPrimaryButton(
            label: l10n.quoteRequestSend,
            isLoading: state.isSending,
            onPressed: state.canSend ? cubit.send : null,
          ),
        ],
      ),
    );
  }
}
