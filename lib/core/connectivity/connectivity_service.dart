import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

/// Reports whether the device can actually reach the internet.
///
/// connectivity_plus only tells us a network interface is up, so we also do a
/// quick DNS lookup to confirm real internet access.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Future<bool> isOnline() async {
    final results = await _connectivity.checkConnectivity();
    return _hasInternet(results);
  }

  /// Emits the current status first and then every change.
  Stream<bool> watch() async* {
    yield await isOnline();
    yield* _connectivity.onConnectivityChanged.asyncMap(_hasInternet);
  }

  Future<bool> _hasInternet(List<ConnectivityResult> results) async {
    if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
      return false;
    }
    try {
      final lookup = await InternetAddress.lookup(
        'firestore.googleapis.com',
      ).timeout(const Duration(seconds: 4));
      return lookup.isNotEmpty && lookup.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}
