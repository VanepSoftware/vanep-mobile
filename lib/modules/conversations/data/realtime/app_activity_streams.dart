import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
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

Stream<bool> watchReachability(Connectivity connectivity) {
  return connectivity.onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  );
}
