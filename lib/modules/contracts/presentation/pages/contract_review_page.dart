import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_checkbox_tile.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/core/ui/vanep_pdf_view.dart';
import 'package:vanep_mobile/core/ui/vanep_primary_button.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_document_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/cubit/contract_review_cubit.dart';
import 'package:vanep_mobile/modules/contracts/presentation/widgets/contract_document_view.dart';

class ContractReviewActions {
  const ContractReviewActions({
    required this.onOpenClauses,
    required this.onSign,
  });

  final VoidCallback onOpenClauses;
  final VoidCallback onSign;
}

class ContractReviewPage extends StatelessWidget {
  const ContractReviewPage({
    required this.caption,
    required this.actions,
    this.pagesBuilder = pdfrxPages,
    super.key,
  });

  final String caption;
  final ContractReviewActions actions;
  final PdfPagesBuilder pagesBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final review = context.read<ContractReviewCubit>();
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: l10n.contractReviewTitle, caption: caption),
      body: SafeArea(
        child: BlocBuilder<ContractDocumentCubit, ContractDocumentState>(
          builder: (context, state) => ContractDocumentView(
            state: state,
            pagesBuilder: pagesBuilder,
            onPageChanged: review.showPage,
          ),
        ),
      ),
      bottomNavigationBar:
          BlocBuilder<ContractReviewCubit, ContractReviewState>(
            builder: (context, state) => SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: BoxDecoration(
                  color: context.palette.card,
                  border: Border(
                    top: BorderSide(color: context.palette.divider),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    VanepCheckboxTile(
                      label: l10n.contractReviewAgree,
                      linkText: l10n.contractReviewAgreeLink,
                      onLinkTap: actions.onOpenClauses,
                      hint: state.hasReadToEnd ? null : l10n.contractReviewHint,
                      value: state.hasAgreed,
                      onChanged: state.hasReadToEnd
                          ? review.changeAgreed
                          : null,
                    ),
                    const SizedBox(height: 8),
                    VanepPrimaryButton(
                      label: l10n.contractSign,
                      onPressed: state.canSign ? actions.onSign : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}
