import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_cubit.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/cubit/driver_negotiations_state.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_actions.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/driver_negotiation_card.dart';
import 'package:vanep_mobile/modules/driver_proposals/presentation/widgets/load_more_listener.dart';
import 'package:vanep_mobile/modules/negotiations/domain/value_objects/negotiation_turn.dart';

Future<void> openClosedNegotiations(
  BuildContext context,
  OpenNegotiationCallback onOpenNegotiation,
) {
  final cubit = context.read<DriverNegotiationsCubit>();
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<DriverNegotiationsCubit>.value(
        value: cubit,
        child: ClosedNegotiationsPage(onOpenNegotiation: onOpenNegotiation),
      ),
    ),
  );
}

class ClosedNegotiationsPage extends StatelessWidget {
  const ClosedNegotiationsPage({required this.onOpenNegotiation, super.key});

  final OpenNegotiationCallback onOpenNegotiation;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<DriverNegotiationsCubit>();
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: l10n.driverProposalsClosedTitle),
      body: BlocBuilder<DriverNegotiationsCubit, DriverNegotiationsState>(
        builder: (context, state) {
          final closed = state.negotiations?.closed ?? const [];
          return LoadMoreListener(
            onLoadMore: cubit.loadMoreClosed,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
              children: [
                if (closed.isNotEmpty)
                  VanepMenuCard(
                    items: [
                      for (final request in closed)
                        driverNegotiationMenuItem(
                          l10n,
                          request: request,
                          status:
                              requestClosureOf(request) ==
                                  RequestClosure.contractedElsewhere
                              ? l10n.driverClosedOutcome
                              : l10n.driverCancelledOutcome,
                          onTap: () => onOpenNegotiation(request.token),
                        ),
                    ],
                  ),
                if (state.isLoadingMore) const LoadingMoreIndicator(),
              ],
            ),
          );
        },
      ),
    );
  }
}
