import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/media/file_saver.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_secondary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/value_objects/contract_pdf.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_view.dart';

class ContractPdfActions {
  const ContractPdfActions({required this.onShare, required this.onSave});

  final Future<bool> Function(ContractPdf pdf) onShare;
  final Future<FileSaveOutcome> Function(ContractPdf pdf) onSave;
}

class ContractPdfPage extends StatelessWidget {
  const ContractPdfPage({
    required this.actions,
    this.pagesBuilder = pdfrxPages,
    super.key,
  });

  final ContractPdfActions actions;
  final PdfPagesBuilder pagesBuilder;

  Future<void> share(BuildContext context, ContractPdf pdf) async {
    final l10n = AppLocalizations.of(context)!;
    final shared = await actions.onShare(pdf);
    if (!shared && context.mounted) {
      VanepFeedback.showError(context, l10n.contractShareError);
    }
  }

  Future<void> save(BuildContext context, ContractPdf pdf) async {
    final l10n = AppLocalizations.of(context)!;
    final outcome = await actions.onSave(pdf);
    if (!context.mounted) return;
    switch (outcome) {
      case FileSaveOutcome.saved:
        VanepFeedback.showInfo(context, l10n.contractSaved);
      case FileSaveOutcome.failed:
        VanepFeedback.showError(context, l10n.contractSaveError);
      case FileSaveOutcome.cancelled:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return BlocBuilder<ContractDocumentCubit, ContractDocumentState>(
      builder: (context, state) {
        final pdf = state.pdf;
        final isReady = state.status == ContractDocumentStatus.ready;
        return Scaffold(
          backgroundColor: context.palette.surface,
          appBar: VanepAppBar(
            title: l10n.contractPdfTitle,
            caption: isReady ? pdf?.fileName : null,
          ),
          body: SafeArea(
            child: ContractDocumentView(
              state: state,
              pagesBuilder: pagesBuilder,
            ),
          ),
          bottomNavigationBar: isReady && pdf != null
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: VanepSecondaryButton(
                            label: l10n.contractShare,
                            icon: Icons.share_outlined,
                            onPressed: () => share(context, pdf),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: VanepSecondaryButton(
                            label: l10n.contractDownload,
                            icon: Icons.download_outlined,
                            onPressed: () => save(context, pdf),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : null,
        );
      },
    );
  }
}
