import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_viewmodel.dart';
import 'providers.dart';

/// true = online, false = offline.
final isOnlineProvider = StreamProvider<bool>((ref) {
  return ref.watch(connectivityServiceProvider).watch();
});

/// Uploads offline changes whenever the device comes back online.
/// Watched once at the app root so it lives for the whole session.
final syncControllerProvider = NotifierProvider<SyncController, int>(
  SyncController.new,
);

class SyncController extends Notifier<int> {
  bool _running = false;
  Timer? _retry;
  int _attempts = 0;

  /// Retry every 10 s (max 12 times) while changes are still pending: right
  /// after reconnecting, Firestore may need a moment before the upload works.
  static const _retryDelay = Duration(seconds: 10);
  static const _maxAttempts = 12;

  @override
  int build() {
    ref.onDispose(() => _retry?.cancel());
    ref.listen<AsyncValue<bool>>(isOnlineProvider, (prev, next) {
      if (next.value == true) {
        _attempts = 0;
        syncNow();
      }
    });
    ref.listen(currentUserProvider, (prev, next) {
      if (next != null) syncNow();
    });
    return 0; // number of plans synced in the last run
  }

  Future<void> syncNow() async {
    if (_running || ref.read(currentUserProvider) == null) return;
    _running = true;
    try {
      final count = await ref.read(planRepositoryProvider).syncPending();
      if (count > 0) state = count;
    } finally {
      _running = false;
    }
    if (!ref.mounted) return;
    final left = ref.read(localCacheProvider).pendingPlans().length;
    final online = ref.read(isOnlineProvider).value ?? false;
    _retry?.cancel();
    if (left > 0 && online && _attempts < _maxAttempts) {
      _attempts++;
      _retry = Timer(_retryDelay, syncNow);
    } else if (left == 0) {
      _attempts = 0;
    }
  }
}
