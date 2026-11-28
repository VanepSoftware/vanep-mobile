import 'package:flutter/material.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_card.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';
import 'package:vanep_mobile/modules/contracts/domain/entities/contract_summary.dart';

class ContractClausesPage extends StatelessWidget {
  const ContractClausesPage({
    required this.summary,
    required this.childrenNames,
    super.key,
  });

  final ContractSummary summary;
  final String childrenNames;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(
        title: l10n.contractClausesTitle,
        caption: l10n.contractClausesCaption(childrenNames),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            l10n.contractClausesIntro,
            style: context.typography.cardSubtitle,
          ),
          for (final clause in summary.clauses) ...[
            const SizedBox(height: 12),
            VanepCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(clause.title, style: context.typography.cardTitle),
                  const SizedBox(height: 4),
                  Text(
                    clause.text,
                    style: context.typography.body.copyWith(height: 1.4),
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
