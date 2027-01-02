import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/di/service_locator.dart';
import 'package:vanep_mobile/core/legal/legal_page.dart';
import 'package:vanep_mobile/core/legal/legal_page_opener.dart';
import 'package:vanep_mobile/core/ui/vanep_feedback.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

Future<void> openLegalPageOrWarn(BuildContext context, LegalPage page) async {
  final opened = await getIt<LegalPageOpener>().openLegalPage(page);
  if (opened || !context.mounted) return;
  VanepFeedback.showError(
    context,
    AppLocalizations.of(context)!.legalPageOpenFailure,
  );
}

/// Consent sentence of the sign-up forms. Taps outside the links are left to
/// the surrounding checkbox row.
class VanepLegalConsentText extends StatefulWidget {
  const VanepLegalConsentText({required this.style, super.key});

  final TextStyle style;

  @override
  State<VanepLegalConsentText> createState() => VanepLegalConsentTextState();
}

class VanepLegalConsentTextState extends State<VanepLegalConsentText> {
  late final Map<LegalPage, TapGestureRecognizer> recognizers = {
    for (final page in LegalPage.values)
      page: TapGestureRecognizer()
        ..onTap = () => openLegalPageOrWarn(context, page),
  };

  @override
  void dispose() {
    for (final recognizer in recognizers.values) {
      recognizer.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final labels = {
      l10n.legalTermsOfUse: LegalPage.termsOfUse,
      l10n.legalPrivacyPolicy: LegalPage.privacyPolicy,
    };
    return Text.rich(
      TextSpan(
        children: buildLinkedSpans(
          sentence: l10n.legalConsentSentence(
            l10n.legalTermsOfUse,
            l10n.legalPrivacyPolicy,
          ),
          links: {
            for (final MapEntry(key: label, value: page) in labels.entries)
              label: recognizers[page]!,
          },
          linkStyle: TextStyle(
            color: context.palette.action,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.underline,
            decorationColor: context.palette.action,
          ),
        ),
      ),
      style: widget.style,
    );
  }
}

List<InlineSpan> buildLinkedSpans({
  required String sentence,
  required Map<String, GestureRecognizer> links,
  required TextStyle linkStyle,
}) {
  final spans = <InlineSpan>[];
  sentence.splitMapJoin(
    RegExp(links.keys.map(RegExp.escape).join('|')),
    onMatch: (match) {
      final label = match[0]!;
      spans.add(
        TextSpan(text: label, style: linkStyle, recognizer: links[label]),
      );
      return label;
    },
    onNonMatch: (text) {
      if (text.isNotEmpty) spans.add(TextSpan(text: text));
      return text;
    },
  );
  return spans;
}
