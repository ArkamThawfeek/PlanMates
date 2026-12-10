import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/plan.dart';
import 'auth_viewmodel.dart';
import 'plans_viewmodel.dart';
import 'providers.dart';

/// Plans whose latest activity the signed-in user has not read yet.
///
/// Re-calculated automatically whenever the user's plans change (new
/// activity arrives from Firestore) or the read state changes, so the bell
/// badge is always correct on every page.
final unreadNotificationsProvider = Provider<List<Plan>>((ref) {
  final uid = ref.watch(currentUserProvider)?.uid;
  final plans = ref.watch(myPlansProvider).value ?? const <Plan>[];
  if (uid == null) return const [];

  final cache = ref.watch(localCacheProvider);

  // First time on this device: start counting from now, so old activity
  // is not suddenly shown as "new".
  if (cache.notificationsReadAt(uid) == null) {
    cache.markAllNotificationsRead(uid, notify: false);
    return const [];
  }

  final List<Plan> unread = [];
  for (final plan in plans) {
    if (cache.isActivityUnread(uid, plan)) unread.add(plan);
  }
  return unread;
});

/// Number shown on the bell badge (0 = hide the badge).
final unreadNotificationCountProvider = Provider<int>(
  (ref) => ref.watch(unreadNotificationsProvider).length,
);

/// Call when the user opens the notifications: everything becomes read.
Future<void> markAllNotificationsRead(WidgetRef ref) async {
  final uid = ref.read(currentUserProvider)?.uid;
  if (uid == null) return;
  await ref.read(localCacheProvider).markAllNotificationsRead(uid);
}
