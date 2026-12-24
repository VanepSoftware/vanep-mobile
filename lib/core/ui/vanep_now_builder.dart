import 'dart:async';

import 'package:material_ui/material_ui.dart';

// Rebuilds at every new minute, for what changes just because time passed. The
// timer stops while the device sleeps, so coming back to the app rebuilds too.
class VanepNowBuilder extends StatefulWidget {
  const VanepNowBuilder({
    required this.builder,
    this.clock = DateTime.now,
    super.key,
  });

  final Widget Function(BuildContext context, DateTime now) builder;
  final DateTime Function() clock;

  @override
  State<VanepNowBuilder> createState() => VanepNowBuilderState();
}

class VanepNowBuilderState extends State<VanepNowBuilder> {
  Timer? nextMinute;

  late final AppLifecycleListener lifecycle;

  @override
  void initState() {
    super.initState();
    scheduleNextMinute();
    lifecycle = AppLifecycleListener(
      onResume: () => setState(scheduleNextMinute),
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    nextMinute?.cancel();
    super.dispose();
  }

  void scheduleNextMinute() {
    final now = widget.clock();
    nextMinute?.cancel();
    nextMinute = Timer(
      const Duration(minutes: 1) -
          Duration(seconds: now.second, milliseconds: now.millisecond),
      () => setState(scheduleNextMinute),
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.clock());
}
