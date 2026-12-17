import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_notice_banner.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_detail_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/formatters/contract_detail_view.dart';

// The notice on top of a contract whose PDF is not ready: blue while the back
// is still generating it, yellow once it failed.
class ContractDocumentNotice extends StatelessWidget {
  const ContractDocumentNotice({
    required this.document,
    required this.notice,
    super.key,
  });

  final ContractDocumentView document;
  final ContractDocumentNoticeView notice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isUnavailable = document == ContractDocumentView.unavailable;
    return VanepNoticeBanner(
      tone: isUnavailable ? VanepNoticeTone.attention : VanepNoticeTone.info,
      icon: switch (document) {
        ContractDocumentView.slow => Icons.schedule,
        _ => Icons.description_outlined,
      },
      leading: document == ContractDocumentView.generating
          ? CircularProgressIndicator(
              strokeWidth: 2.2,
              color: context.palette.action,
            )
          : null,
      title: notice.title,
      message: notice.message,
      actionLabel: notice.offersRefresh ? l10n.contractDocumentRefresh : null,
      actionIcon: Icons.refresh,
      onAction: notice.offersRefresh
          ? () => context.read<ContractDetailCubit>().refresh()
          : null,
    );
  }
}

// The gray, disabled footer of a contract that cannot be reviewed yet.
class ContractDocumentFooter extends StatelessWidget {
  const ContractDocumentFooter({required this.footer, super.key});

  final ContractDocumentFooterView footer;

  @override
  Widget build(BuildContext context) {
    return VanepBottomBar(
      child: VanepPrimaryButton(
        label: footer.label,
        onPressed: null,
        neutralWhenDisabled: true,
        leading: footer.isWorking
            ? CircularProgressIndicator(
                strokeWidth: 2,
                color: context.palette.disabledText,
              )
            : null,
      ),
    );
  }
}

// Holds the automatic reads of the contract while the app is in the
// background, and reads once when it comes back.
class ContractDocumentLifecycle extends StatefulWidget {
  const ContractDocumentLifecycle({required this.child, super.key});

  final Widget child;

  @override
  State<ContractDocumentLifecycle> createState() =>
      ContractDocumentLifecycleState();
}

class ContractDocumentLifecycleState extends State<ContractDocumentLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cubit = context.read<ContractDetailCubit>();
    switch (state) {
      case AppLifecycleState.resumed:
        cubit.resume();
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        cubit.pause();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
