import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:vanep_mobile/core/app_update/min_app_version.dart';
import 'package:vanep_mobile/core/app_update/play_store.dart';
import 'package:vanep_mobile/core/design_system/vanep_colors.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

/// Blocks the app when the installed version is below [minAppVersion].
///
/// [minAppVersion] comes from Firebase Remote Config, so the team can raise it
/// without shipping a release. The wall does not consult the Play Store
/// listing: it compares only the semantic [versionName] (`1.0.0 < 1.0.1`).
/// When [minAppVersion] is null, invalid, or `"0.0.0"` (the in-app default
/// used when the Remote Config fetch fails), nothing is blocked.
///
/// The update button opens the Play Store via `market://`, with an HTTPS
/// fallback. Tapping outside or using the system back button does not dismiss
/// the wall.
class VanepUpgradeWall extends StatefulWidget {
  const VanepUpgradeWall({
    required this.child,
    this.minAppVersion,
    this.installedVersion,
    this.openPlayStore,
    super.key,
  });

  final Widget child;

  /// Minimum supported version; below it the app is blocked.
  final String? minAppVersion;

  /// Overrides [PackageInfo.version] (used by tests).
  final String? installedVersion;

  /// Overrides opening the Play Store (used by tests).
  final Future<void> Function()? openPlayStore;

  @override
  State<VanepUpgradeWall> createState() => _VanepUpgradeWallState();
}

class _VanepUpgradeWallState extends State<VanepUpgradeWall> {
  String? _installedVersion;

  @override
  void initState() {
    super.initState();
    final override = widget.installedVersion;
    if (override != null) {
      _installedVersion = override;
      return;
    }
    PackageInfo.fromPlatform().then((info) {
      if (!mounted) return;
      setState(() => _installedVersion = info.version);
    });
  }

  bool get _blocked => isBelowMinAppVersion(
    installedVersion: _installedVersion,
    minAppVersion: widget.minAppVersion,
  );

  Future<void> _openStore() async {
    final open = widget.openPlayStore ?? openVanepPlayStore;
    await open();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: !_blocked,
      child: Stack(
        children: [
          widget.child,
          if (_blocked && l10n != null) ...[
            const ModalBarrier(
              dismissible: false,
              color: VanepColors.modalBarrier,
            ),
            Center(
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(l10n.upgradeWallTitle),
                content: Text(l10n.upgradeWallBody),
                actions: [
                  TextButton(
                    onPressed: _openStore,
                    child: Text(l10n.upgradeWallButton),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
