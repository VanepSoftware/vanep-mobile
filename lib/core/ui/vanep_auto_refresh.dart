import 'dart:async';

import 'package:flutter/widgets.dart';

final RouteObserver<PageRoute<dynamic>> pageRouteObserver =
    RouteObserver<PageRoute<dynamic>>();

/// Reads the screen again when it comes back into view and when [changes]
/// says that something changed elsewhere, so nobody has to pull to refresh.
class VanepAutoRefresh extends StatefulWidget {
  const VanepAutoRefresh({
    required this.changes,
    required this.onRefresh,
    required this.child,
    super.key,
  });

  final Stream<void> changes;

  final void Function(BuildContext context) onRefresh;

  final Widget child;

  @override
  State<VanepAutoRefresh> createState() => VanepAutoRefreshState();
}

class VanepAutoRefreshState extends State<VanepAutoRefresh> with RouteAware {
  late final StreamSubscription<void> subscription;

  bool isCovered = false;

  @override
  void initState() {
    super.initState();
    subscription = widget.changes.listen((_) => refreshIfVisible());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) pageRouteObserver.subscribe(this, route);
  }

  @override
  void didPushNext() => isCovered = true;

  @override
  void didPopNext() {
    isCovered = false;
    refreshIfVisible();
  }

  // A covered screen waits: it is read when it comes back into view.
  void refreshIfVisible() {
    if (mounted && !isCovered) widget.onRefresh(context);
  }

  @override
  void dispose() {
    pageRouteObserver.unsubscribe(this);
    subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
