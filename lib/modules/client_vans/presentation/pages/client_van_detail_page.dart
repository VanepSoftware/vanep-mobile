import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_now_builder.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/client_van_actions.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_cubit.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/cubit/client_vans_state.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/formatters/client_vans_labels.dart';
import 'package:vanep_mobile/modules/client_vans/presentation/widgets/client_van_view.dart';

Future<void> openClientVanDetail(
  BuildContext context, {
  required ClientVansCubit vansCubit,
  required String vanToken,
  required ClientVanActions actions,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider<ClientVansCubit>.value(
        value: vansCubit,
        child: ClientVanDetailPage(vanToken: vanToken, actions: actions),
      ),
    ),
  );
}

// The van opened from a dependent: the same content of the Vans tab, on a page
// of its own.
class ClientVanDetailPage extends StatelessWidget {
  const ClientVanDetailPage({
    required this.vanToken,
    required this.actions,
    this.clock = DateTime.now,
    super.key,
  });

  final String vanToken;
  final ClientVanActions actions;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // A van that leaves the list while it is open stays as it was.
    return BlocBuilder<ClientVansCubit, ClientVansState>(
      buildWhen: (_, current) => findOpenVan(current) != null,
      builder: (context, state) {
        final van = findOpenVan(state);
        if (van == null) return const Scaffold(appBar: VanepAppBar());
        final passengers = clientVanPassengerNames(l10n, van);
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: clientVanTitle(l10n, van),
            caption: passengers.isEmpty ? null : passengers,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            children: [
              VanepNowBuilder(
                clock: clock,
                builder: (context, now) =>
                    ClientVanView(van: van, now: now, actions: actions),
              ),
            ],
          ),
        );
      },
    );
  }

  ClientVan? findOpenVan(ClientVansState state) {
    for (final van in state.vans) {
      if (van.token == vanToken) return van;
    }
    return null;
  }
}
