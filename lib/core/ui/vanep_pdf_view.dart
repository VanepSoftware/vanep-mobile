import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';
import 'package:vanep_mobile/core/ui/vanep_page_chrome.dart';
import 'package:vanep_mobile/l10n/app_localizations.dart';

typedef PdfPagesBuilder = Widget Function(
  BuildContext context, {
  required String path,
  required void Function(int pageCount) onReady,
  required ValueChanged<int> onPageChanged,
  required VoidCallback onError,
});

typedef PdfPagePosition = void Function(int page, int pageCount);

// The only code that imports pdfrx (R10b): every PDF of the app opens here.
Widget pdfrxPages(
  BuildContext context, {
  required String path,
  required void Function(int pageCount) onReady,
  required ValueChanged<int> onPageChanged,
  required VoidCallback onError,
}) {
  return PdfViewer.file(
    path,
    params: PdfViewerParams(
      onViewerReady: (document, _) => onReady(document.pages.length),
      onPageChanged: (page) {
        if (page != null) onPageChanged(page);
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onError());
        return const SizedBox.shrink();
      },
    ),
  );
}

class VanepPdfView extends StatefulWidget {
  const VanepPdfView({
    required this.path,
    this.onPageChanged,
    this.pagesBuilder = pdfrxPages,
    super.key,
  });

  final String path;
  final PdfPagePosition? onPageChanged;
  final PdfPagesBuilder pagesBuilder;

  @override
  State<VanepPdfView> createState() => VanepPdfViewState();
}

class VanepPdfViewState extends State<VanepPdfView> {
  int page = 1;
  int? pageCount;
  bool failed = false;

  void showReady(int count) {
    setState(() => pageCount = count);
    widget.onPageChanged?.call(page, count);
  }

  void showPage(int current) {
    final count = pageCount;
    setState(() => page = current);
    if (count != null) widget.onPageChanged?.call(current, count);
  }

  void showFailure() => setState(() => failed = true);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (failed) return VanepPdfOpenError(message: l10n.pdfViewerOpenError);
    final count = pageCount;
    return Stack(
      children: [
        Positioned.fill(
          child: widget.pagesBuilder(
            context,
            path: widget.path,
            onReady: showReady,
            onPageChanged: showPage,
            onError: showFailure,
          ),
        ),
        if (count != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: 16,
            child: Center(
              child: VanepPdfPageIndicator(
                label: l10n.pdfViewerPageIndicator(page, count),
              ),
            ),
          ),
      ],
    );
  }
}

class VanepPdfPageIndicator extends StatelessWidget {
  const VanepPdfPageIndicator({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Text(label, style: context.typography.cardSubtitle),
      ),
    );
  }
}

class VanepPdfOpenError extends StatelessWidget {
  const VanepPdfOpenError({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: context.typography.body,
        ),
      ),
    );
  }
}

class VanepPdfViewerPage extends StatelessWidget {
  const VanepPdfViewerPage({
    required this.path,
    required this.title,
    this.caption,
    this.actions = const [],
    this.onPageChanged,
    this.pagesBuilder = pdfrxPages,
    super.key,
  });

  final String path;
  final String title;
  final String? caption;
  final List<Widget> actions;
  final PdfPagePosition? onPageChanged;
  final PdfPagesBuilder pagesBuilder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.surface,
      appBar: VanepAppBar(title: title, caption: caption, actions: actions),
      body: SafeArea(
        child: VanepPdfView(
          path: path,
          onPageChanged: onPageChanged,
          pagesBuilder: pagesBuilder,
        ),
      ),
    );
  }
}
