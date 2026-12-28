import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/formatters/phone_formatter.dart';
import 'package:vanep_mobile/core/phone/phone_caller.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/core/ui/vanep_sheet.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';

String? callablePhoneOf(ClientVanDriver driver) {
  final phone = driver.phone?.trim() ?? '';
  return phone.isEmpty ? null : phone;
}

// A device that cannot call, such as a tablet, shows the number to copy.
Future<void> callDriver(BuildContext context, String phone) async {
  final called = await getIt<PhoneCaller>().callPhone(phone);
  if (called || !context.mounted) return;
  final copied = await showVanepSheet<bool>(
    context: context,
    builder: (_) => DriverPhoneSheet(phone: phone),
  );
  if (copied != true || !context.mounted) return;
  VanepFeedback.showInfo(
    context,
    AppLocalizations.of(context)!.clientVanPhoneCopied,
  );
}

class DriverPhoneSheet extends StatelessWidget {
  const DriverPhoneSheet({required this.phone, super.key});

  final String phone;

  Future<void> copyPhone(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VanepSheetHandle(),
            const SizedBox(height: 8),
            VanepSheetHeader(title: l10n.clientVanDriverPhoneTitle),
            const SizedBox(height: 8),
            Text(
              formatProfilePhone(phone, ''),
              style: context.typography.cardTitle.copyWith(fontSize: 18),
            ),
            const SizedBox(height: 16),
            VanepPrimaryButton(
              label: l10n.clientVanCopyPhone,
              leadingIcon: Icons.copy_rounded,
              onPressed: () => copyPhone(context),
            ),
          ],
        ),
      ),
    );
  }
}
