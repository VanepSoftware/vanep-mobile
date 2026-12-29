import 'dart:async';

import 'package:flutter/widgets.dart';

Stream<bool> watchAppForeground() {
  final controller = StreamController<bool>.broadcast();
  AppLifecycleListener(
    onResume: () => controller.add(true),
    onHide: () => controller.add(false),
    onDetach: () => controller.add(false),
  );
  return controller.stream;
}
