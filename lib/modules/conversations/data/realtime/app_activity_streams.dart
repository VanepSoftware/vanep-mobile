import 'package:connectivity_plus/connectivity_plus.dart';

Stream<bool> watchReachability(Connectivity connectivity) {
  return connectivity.onConnectivityChanged.map(
    (results) => results.any((result) => result != ConnectivityResult.none),
  );
}
