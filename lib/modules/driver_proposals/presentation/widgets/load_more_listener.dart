import 'package:material_ui/material_ui.dart';
import 'package:vanep_mobile/core/design_system/vanep_theme_context.dart';

const negotiationsPrefetchExtent = 320.0;

class LoadMoreListener extends StatelessWidget {
  const LoadMoreListener({
    required this.onLoadMore,
    required this.child,
    super.key,
  });

  final VoidCallback? onLoadMore;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < negotiationsPrefetchExtent) {
          onLoadMore?.call();
        }
        return false;
      },
      child: child,
    );
  }
}

class LoadingMoreIndicator extends StatelessWidget {
  const LoadingMoreIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: CircularProgressIndicator(color: context.palette.action),
      ),
    );
  }
}
