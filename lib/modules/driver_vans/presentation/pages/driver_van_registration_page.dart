import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_cubit.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/cubit/driver_vans_state.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/widgets/driver_vans_section.dart';
import 'package:vanep_mobile/modules/driver_vans/presentation/widgets/van_registration_form.dart';

class DriverVanRegistrationPage extends StatelessWidget {
  const DriverVanRegistrationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return BlocListener<DriverVansCubit, DriverVansState>(
      listenWhen: (previous, current) =>
          current.notice != null && previous.notice != current.notice,
      listener: (context, state) {
        final registered = state.notice is VanRegisteredNotice;
        presentDriverVansNotice(context, l10n, state);
        if (registered) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: context.palette.card,
        appBar: const VanepAppBar(),
        bottomNavigationBar: VanepBottomBar(
          child: BlocBuilder<DriverVansCubit, DriverVansState>(
            buildWhen: (previous, current) =>
                previous.isRegistering != current.isRegistering,
            builder: (context, state) => VanRegisterButton(state: state),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            VanepPageHeader(title: l10n.vanCentralRegisterAction),
            const VanRegistrationForm(showSubmitButton: false),
          ],
        ),
      ),
    );
  }
}
