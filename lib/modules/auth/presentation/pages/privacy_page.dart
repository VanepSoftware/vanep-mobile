import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_legal_consent_text.dart';
import 'package:vanep_mobile/core/ui/vanep_menu_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_cubit.dart';
import 'package:vanep_mobile/modules/auth/presentation/cubit/auth_state.dart';
import 'package:vanep_mobile/modules/auth/presentation/pages/change_password_page.dart';

Future<void> openPrivacyPage(BuildContext context) {
  return Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const PrivacyPage()));
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final profile = context.select(
      (AuthCubit cubit) => switch (cubit.state) {
        AuthAuthenticated(:final session) => session.profile,
        _ => null,
      },
    );
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: l10n.profilePrivacy),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          VanepMenuCard(
            items: [
              if (profile != null && profile.hasPassword)
                VanepMenuItem(
                  label: l10n.changePasswordTitle,
                  icon: Icons.lock_outline,
                  onTap: () =>
                      changePassword(context, email: profile.email ?? ''),
                ),
              VanepMenuItem(
                label: l10n.legalTermsOfUse,
                icon: Icons.description_outlined,
                onTap: () => openLegalPageOrWarn(context, LegalPage.termsOfUse),
              ),
              VanepMenuItem(
                label: l10n.legalPrivacyPolicy,
                icon: Icons.policy_outlined,
                onTap: () =>
                    openLegalPageOrWarn(context, LegalPage.privacyPolicy),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> changePassword(
  BuildContext context, {
  required String email,
}) async {
  final isChanged = await openChangePassword(context, email: email);
  if (!isChanged || !context.mounted) return;
  VanepFeedback.showInfo(
    context,
    AppLocalizations.of(context)!.changePasswordDone,
  );
}
