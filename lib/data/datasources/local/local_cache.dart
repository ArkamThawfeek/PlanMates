import 'dart:async';
import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../../models/app_user.dart';
import '../../models/plan.dart';

/// Local storage with Hive CE.
///
/// * `plans` box: every plan of the signed-in user as JSON, so Home, My Plans
///   and Plan Details work offline, even after an app restart.
/// * `settings` box: remember-me flag, last email, cached profile and the ids
///   of plans that were created offline and still need to be uploaded.
class LocalCache {
  LocalCache._(this._plans, this._settings);

  static const _plansBox = 'plans';
  static const _settingsBox = 'settings';

  final Box<String> _plans;
  final Box<dynamic> _settings;
  final _changes = StreamController<void>.broadcast();

  static Future<LocalCache> open() async {
    await Hive.initFlutter();
    final plans = await Hive.openBox<String>(_plansBox);
    final settings = await Hive.openBox<dynamic>(_settingsBox);
    return LocalCache._(plans, settings);
  }

  /// Fires whenever cached plans change.
  Stream<void> get changes => _changes.stream;

  // ---------------- Plans ----------------

  List<Plan> getPlans() {
    final list = <Plan>[];
    for (final key in _plans.keys) {
      final plan = getPlan(key.toString());
      if (plan != null) list.add(plan);
    }
    return list;
  }

  Plan? getPlan(String id) {
    final raw = _plans.get(id);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return Plan.fromMap(id, map);
    } catch (_) {
      return null; // corrupted entry: ignore instead of crashing
    }
  }

  Future<void> putPlan(Plan plan, {bool notify = true}) async {
    await _plans.put(plan.id, jsonEncode(plan.toMap(forFirestore: false)));
    if (notify) _changes.add(null);
  }

  Future<void> removePlan(String id) async {
    await _plans.delete(id);
    await unmarkPendingCreate(id);
    _changes.add(null);
  }

  List<Plan> pendingPlans() => getPlans().where((p) => p.syncPending).toList();

  /// Merges a list of plans from Firestore into the cache.
  ///
  /// Last-write-wins on `updatedAt`: a local pending edit is only kept if it is
  /// newer than the server copy. When [complete] is true (data came from the
  /// server) cached plans that are no longer returned are removed.
  Future<void> mergeRemote(List<Plan> remote, {required bool complete}) async {
    final remoteIds = <String>{};
    for (final r in remote) {
      remoteIds.add(r.id);
      final local = getPlan(r.id);
      if (local != null &&
          local.syncPending &&
          !r.updatedAt.isAfter(local.updatedAt)) {
        continue; // keep the newer local edit; the sync service uploads it
      }
      await putPlan(r, notify: false);
    }
    if (complete) {
      for (final p in getPlans()) {
        if (!remoteIds.contains(p.id) && !p.syncPending) {
          await _plans.delete(p.id);
        }
      }
    }
    _changes.add(null);
  }

  Future<void> clearPlans() async {
    await _plans.clear();
    await _settings.delete('pendingCreates');
    _changes.add(null);
  }

  // ---------------- Offline creates ----------------

  Set<String> get pendingCreates =>
      ((_settings.get('pendingCreates') as List?) ?? const [])
          .map((e) => e.toString())
          .toSet();

  Future<void> markPendingCreate(String id) =>
      _settings.put('pendingCreates', [...pendingCreates, id]);

  Future<void> unmarkPendingCreate(String id) => _settings.put(
    'pendingCreates',
    pendingCreates.where((e) => e != id).toList(),
  );

  // ---------------- Notifications (bell badge) ----------------
  //
  // A plan's latest activity ("Sam voted on a date") is a notification.
  // It is unread when it happened after the user last opened the bell, and
  // after the user's own last action on that plan (so you are never notified
  // about your own vote or edit). Saved per user as
  // { '*': time the bell was last opened, '<planId>': time of my last action }.

  static const _allKey = '*';

  String _seenKey(String uid) => 'notificationsSeen_$uid';

  Map<String, int> _seenTimes(String uid) {
    final raw = _settings.get(_seenKey(uid));
    final Map<String, int> times = {};
    if (raw is Map) {
      for (final key in raw.keys) {
        times[key.toString()] = (raw[key] as num).toInt();
      }
    }
    return times;
  }

  Future<void> _saveSeenTime(
    String uid,
    String key, {
    bool notify = true,
  }) async {
    final times = _seenTimes(uid);
    times[key] = DateTime.now().millisecondsSinceEpoch;
    await _settings.put(_seenKey(uid), times);
    // Tell the plan lists to refresh so the badge count updates right away.
    if (notify) _changes.add(null);
  }

  /// When the user last opened the notifications (null = never on this device).
  DateTime? notificationsReadAt(String uid) {
    final ms = _seenTimes(uid)[_allKey];
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  /// Marks every notification as read (user opened the bell).
  Future<void> markAllNotificationsRead(String uid, {bool notify = true}) =>
      _saveSeenTime(uid, _allKey, notify: notify);

  /// Marks one plan's activity as seen (the user just acted on that plan).
  Future<void> markPlanActivitySeen(String uid, String planId) =>
      _saveSeenTime(uid, planId);

  /// True when [plan] has activity the user has not seen yet.
  bool isActivityUnread(String uid, Plan plan) {
    if (plan.lastActivity.isEmpty) return false;
    final times = _seenTimes(uid);
    final allMs = times[_allKey] ?? 0;
    final planMs = times[plan.id] ?? 0;
    // Use whichever "seen" time is the latest.
    int seenMs = allMs;
    if (planMs > allMs) seenMs = planMs;
    return plan.lastActivityAt.millisecondsSinceEpoch > seenMs;
  }

  // ---------------- Settings ----------------

  bool get rememberMe => (_settings.get('rememberMe') as bool?) ?? true;
  Future<void> setRememberMe(bool value) => _settings.put('rememberMe', value);

  String? get lastEmail => _settings.get('lastEmail') as String?;
  Future<void> setLastEmail(String? email) => email == null
      ? _settings.delete('lastEmail')
      : _settings.put('lastEmail', email);

  AppUser? get cachedUser {
    final m = _settings.get('user');
    if (m is! Map) return null;
    return AppUser(
      uid: m['uid'] as String? ?? '',
      name: m['name'] as String? ?? '',
      email: m['email'] as String? ?? '',
    );
  }

  Future<void> cacheUser(AppUser user) => _settings.put('user', {
    'uid': user.uid,
    'name': user.name,
    'email': user.email,
  });

  Future<void> clearUser() => _settings.delete('user');
}
