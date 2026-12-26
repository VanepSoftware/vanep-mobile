import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_avatar.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_person_avatar.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/client_vans/domain/entities/client_van.dart';

class ClientVanDriverCard extends StatelessWidget {
  const ClientVanDriverCard({
    required this.driver,
    required this.onChat,
    required this.onCall,
    super.key,
  });

  final ClientVanDriver driver;
  final VoidCallback onChat;

  // Null when the driver has no phone to call.
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onCall = this.onCall;
    return Semantics(
      container: true,
      child: VanepCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            VanepAvatar(
              size: 40,
              photoUrl: driver.photoUrl,
              initials: initialsOf(driver.name),
              backgroundColor: context.palette.avatarBlueSurface,
              foregroundColor: context.palette.avatarBlueText,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driver.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.typography.sectionTitle,
                  ),
                  Text(
                    l10n.clientVansDriverRole,
                    style: context.typography.cardSubtitle,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ClientVanContactButton(
              icon: Icons.chat_bubble_outline_rounded,
              tooltip: l10n.clientVansChatDriver,
              onPressed: onChat,
            ),
            if (onCall != null) ...[
              const SizedBox(width: 8),
              ClientVanContactButton(
                icon: Icons.phone_outlined,
                tooltip: l10n.clientVansCallDriver(driver.name),
                onPressed: onCall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ClientVanContactButton extends StatelessWidget {
  const ClientVanContactButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(44),
        foregroundColor: context.palette.textPrimary,
        side: BorderSide(color: context.palette.inputBorder),
      ),
      icon: Icon(icon, size: 20),
    );
  }
}
