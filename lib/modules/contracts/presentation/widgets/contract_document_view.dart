import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_error_view.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';

class ContractDocumentView extends StatelessWidget {
  const ContractDocumentView({
    required this.state,
    required this.pagesBuilder,
    this.onPageChanged,
    super.key,
  });

  final ContractDocumentState state;
  final PdfPagesBuilder pagesBuilder;
  final PdfPagePosition? onPageChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pdf = state.pdf;
    return BlocListener<ContractDocumentCubit, ContractDocumentState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          current.status == ContractDocumentStatus.notReady,
      listener: (context, _) =>
          Navigator.of(context).pop(ContractDocumentExit.notReady),
      child: switch (state.status) {
        ContractDocumentStatus.ready when pdf != null => VanepPdfView(
          path: pdf.path,
          pagesBuilder: pagesBuilder,
          onPageChanged: onPageChanged,
        ),
        ContractDocumentStatus.failed => VanepErrorView(
          message: l10n.contractPdfError,
          detail: l10n.contractPdfErrorHint,
          retryLabel: l10n.contractRetry,
          onRetry: context.read<ContractDocumentCubit>().load,
        ),
        _ => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: context.palette.action),
              const SizedBox(height: 12),
              Text(
                l10n.contractPdfLoading,
                style: context.typography.cardSubtitle,
              ),
            ],
          ),
        ),
      },
    );
  }
}
