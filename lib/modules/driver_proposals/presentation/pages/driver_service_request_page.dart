import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/domain/value_objects/shift_seats.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_service_request_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_closed_request_card.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_request_sections.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_van_seats.dart';
import 'package:vanep_mobile/modules/negotiations/domain/entities/service_request.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/formatters/negotiation_labels.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/proposal_sections.dart';
import 'package:vanep_mobile/modules/negotiations/presentation/widgets/request_closure_card.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

class DriverServiceRequestPage extends StatelessWidget {
  const DriverServiceRequestPage({
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final DriverNegotiationActions actions;
  final DateTime Function() clock;

  void onStateChanged(BuildContext context, DriverServiceRequestState state) {
    final l10n = AppLocalizations.of(context)!;
    if (state.status == DriverServiceRequestStatus.notFound) {
      VanepFeedback.showError(context, l10n.negotiationFailureNotFound);
      Navigator.of(context).pop(true);
    } else if (state.actionFailure case final failure?) {
      VanepFeedback.showError(
        context,
        negotiationFailureMessage(l10n, failure),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverServiceRequestCubit>();

    return BlocConsumer<DriverServiceRequestCubit, DriverServiceRequestState>(
      listenWhen: (previous, current) =>
          current.status != previous.status ||
          current.actionFailure != previous.actionFailure,
      listener: onStateChanged,
      builder: (context, state) {
        final request = state.request;
        final onChat = request == null ? null : actions.chatWith(request);
        void decline() => declineAndLeave(
          context,
          actions: actions,
          request: request!,
          reload: cubit.load,
        );
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.negotiationHistoryRequestSent,
            caption: request?.clientFirstName,
            actions: [
              if (onChat != null)
                IconButton(
                  tooltip: l10n.clientProposalsChat,
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: onChat,
                ),
            ],
          ),
          body: switch (state.status) {
            DriverServiceRequestStatus.ready when request != null =>
              RefreshIndicator(
                onRefresh: cubit.load,
                child: DriverServiceRequestBody(
                  request: request,
                  closure: requestClosureOf(request),
                  now: clock(),
                  seats: state.canAnswer ? state.seats : const [],
                  onDecline: state.canAnswer ? decline : null,
                ),
              ),
            DriverServiceRequestStatus.loadFailed => VanepErrorView(
              message: l10n.proposalDetailLoadError,
              retryLabel: l10n.clientProposalsRetry,
              onRetry: cubit.load,
            ),
            _ => Center(
              child: CircularProgressIndicator(color: context.palette.action),
            ),
          },
          bottomNavigationBar: request != null && state.canAnswer
              ? VanepBottomBar(
                  child: VanepPrimaryButton(
                    label: l10n.driverRequestComposeProposal,
                    leadingIcon: Icons.request_quote_outlined,
                    onPressed: () => composeAndLeave(
                      context,
                      actions: actions,
                      request: request,
                      reload: cubit.load,
                    ),
                  ),
                )
              : request != null && requestClosureOf(request) != null
              ? DriverClosedRequestFooter(
                  onOpenNegotiations: actions.onOpenNegotiations,
                )
              : null,
        );
      },
    );
  }
}

class DriverServiceRequestBody extends StatelessWidget {
  const DriverServiceRequestBody({
    required this.request,
    required this.now,
    this.closure,
    this.seats = const [],
    this.onDecline,
    super.key,
  });

  final DriverServiceRequest request;
  final DateTime now;
  final RequestClosure? closure;
  final List<ShiftSeats> seats;
  final VoidCallback? onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notes = request.notes;
    final onDecline = this.onDecline;
    final isOpen = onDecline != null;
    final closure = this.closure;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        if (closure != null) ...[
          RequestClosureCard(closure: closure, isDriver: true),
          const SizedBox(height: detailSectionSpacing),
        ],
        DriverRequestHeaderCard(
          request: request,
          status: isOpen ? l10n.driverProposalsNewRequest : null,
          expiry: isOpen
              ? formatProposalExpiry(l10n, request.expiresAt, now)
              : null,
        ),
        const SizedBox(height: detailSectionSpacing),
        DriverStudentsSection(request: request),
        const SizedBox(height: detailSectionSpacing),
        DriverRequestStartSection(request: request),
        if (seats.isNotEmpty) ...[
          const SizedBox(height: detailSectionSpacing),
          DriverShiftSeatsSections(seats: seats),
        ],
        if (notes != null && notes.trim().isNotEmpty) ...[
          const SizedBox(height: detailSectionSpacing),
          DetailQuoteSection(
            title: l10n.driverRequestFamilyMessage,
            text: notes.trim(),
          ),
        ],
        if (onDecline != null) ...[
          const SizedBox(height: detailSectionSpacing),
          VanepSecondaryButton(
            label: l10n.driverRequestDeclineConfirm,
            isDestructive: true,
            onPressed: onDecline,
          ),
        ],
      ],
    );
  }
}
