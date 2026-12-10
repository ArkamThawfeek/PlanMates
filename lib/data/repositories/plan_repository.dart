import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../core/connectivity/connectivity_service.dart';
import '../../core/errors/app_exception.dart';
import '../datasources/local/local_cache.dart';
import '../datasources/remote/plan_remote_datasource.dart';
import '../models/app_user.dart';
import '../models/plan.dart';

/// Single source of truth for plans.
///
/// Reads come from the Hive cache first and are then refreshed by Firestore
/// snapshots. Create / edit works offline: the plan is saved locally with
/// `syncPending = true` and [syncPending] uploads it when the device is back
/// online (last-write-wins on `updatedAt`). Joining, voting, deleting and
/// member management need a connection.
class PlanRepository {
  PlanRepository({
    required PlanRemoteDataSource remote,
    required LocalCache local,
    required ConnectivityService connectivity,
  }) : _remote = remote,
       _local = local,
       _connectivity = connectivity;

  final PlanRemoteDataSource _remote;
  final LocalCache _local;
  final ConnectivityService _connectivity;

  static const _timeout = Duration(seconds: 15);
  static const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final _random = Random.secure();

  /// The user's own actions should not appear as new notifications, so after
  /// each action we remember that this plan's latest activity was seen.
  Future<void> _markOwnActivity(String uid, String planId) =>
      _local.markPlanActivitySeen(uid, planId);

  // ---------------- Reads ----------------

  /// Plans the user belongs to: cached plans first, then live updates.
  Stream<List<Plan>> watchMyPlans(String uid) {
    late StreamController<List<Plan>> controller;
    StreamSubscription<void>? localSub;
    StreamSubscription<RemotePlans>? remoteSub;

    List<Plan> current() =>
        _local.getPlans().where((p) => p.isMember(uid)).toList();

    controller = StreamController<List<Plan>>(
      onListen: () {
        controller.add(current());
        localSub = _local.changes.listen((_) => controller.add(current()));
        remoteSub = _remote
            .watchMyPlans(uid)
            .listen(
              (result) =>
                  _local.mergeRemote(result.plans, complete: !result.fromCache),
              onError: (Object e) {
                // Keep showing cached data; only surface the error if we have none.
                if (current().isEmpty) controller.addError(e);
              },
            );
      },
      onCancel: () async {
        await localSub?.cancel();
        await remoteSub?.cancel();
      },
    );
    return controller.stream;
  }

  /// Any single plan (used for plans the user has not joined yet).
  Stream<Plan?> watchPlan(String id) async* {
    final cached = _local.getPlan(id);
    if (cached != null) yield cached;
    yield* _remote.watchPlan(id);
  }

  Stream<List<Plan>> watchPublicPlans() => _remote.watchPublicPlans();

  // ---------------- Create / edit (works offline) ----------------

  String newId() => _remote.newId();

  String generateCode() => List.generate(
    6,
    (_) => _codeChars[_random.nextInt(_codeChars.length)],
  ).join();

  Future<String> _uniqueCode() async {
    for (var i = 0; i < 5; i++) {
      final code = generateCode();
      if (!await _remote.codeExists(code).timeout(_timeout)) return code;
    }
    throw const AppException('Could not generate an invite code. Try again.');
  }

  /// Saves a new or edited plan. Returns the saved plan (with its invite code).
  Future<Plan> savePlan(Plan plan, {required bool isNew}) async {
    if (await _connectivity.isOnline()) {
      try {
        var toSave = plan;
        if (isNew) {
          toSave = plan.copyWith(inviteCode: await _uniqueCode());
          await _remote.create(toSave).timeout(_timeout);
        } else {
          await _remote
              .update(plan.id, plan.editableFields())
              .timeout(_timeout);
        }
        toSave = toSave.copyWith(syncPending: false);
        await _local.putPlan(toSave);
        await _markOwnActivity(plan.hostId, plan.id);
        return toSave;
      } on TimeoutException {
        // fall through to offline save
      } on FirebaseException catch (e) {
        if (e.code != 'unavailable') rethrow;
      }
    }
    // Offline: keep it locally and upload later.
    final pending = plan.copyWith(syncPending: true);
    await _local.putPlan(pending);
    if (isNew) await _local.markPendingCreate(plan.id);
    await _markOwnActivity(plan.hostId, plan.id);
    return pending;
  }

  /// Uploads plans that were created or edited offline.
  /// Returns how many plans were synced.
  Future<int> syncPending() async {
    final pending = _local.pendingPlans();
    if (pending.isEmpty || !await _connectivity.isOnline()) return 0;
    var synced = 0;
    for (final local in pending) {
      try {
        final remote = await _remote.getFromServer(local.id).timeout(_timeout);
        final createdOffline = _local.pendingCreates.contains(local.id);
        if (remote == null) {
          if (createdOffline) {
            var plan = local;
            if (await _remote.codeExists(local.inviteCode)) {
              plan = plan.copyWith(inviteCode: await _uniqueCode());
            }
            await _remote.create(plan).timeout(_timeout);
            await _local.putPlan(plan.copyWith(syncPending: false));
          } else {
            await _local.removePlan(local.id); // deleted by the host meanwhile
          }
        } else if (remote.updatedAt.isAfter(local.updatedAt)) {
          await _local.putPlan(remote); // server copy is newer: it wins
        } else {
          await _remote
              .update(local.id, local.editableFields())
              .timeout(_timeout);
          await _local.putPlan(local.copyWith(syncPending: false));
        }
        await _local.unmarkPendingCreate(local.id);
        synced++;
      } catch (e) {
        // Leave it pending; the sync controller retries shortly.
        debugPrint('PlanMates sync: ${local.id} not synced yet ($e)');
      }
    }
    return synced;
  }

  /// Host actions that only change editable fields also work offline.
  Future<Plan> updateStatus(Plan plan, PlanStatus status, String activity) {
    final now = DateTime.now();
    return savePlan(
      plan.copyWith(
        status: status,
        votingClosed: status != PlanStatus.voting ? true : null,
        lastActivity: activity,
        lastActivityAt: now,
        updatedAt: now,
      ),
      isNew: false,
    );
  }

  // ---------------- Online-only actions ----------------

  Future<void> _requireOnline() async {
    if (!await _connectivity.isOnline()) throw AppException.offline;
  }

  Future<void> deletePlan(Plan plan) async {
    if (_local.pendingCreates.contains(plan.id)) {
      await _local.removePlan(plan.id); // never uploaded: just drop it
      return;
    }
    await _requireOnline();
    await _remote.delete(plan.id).timeout(_timeout);
    await _local.removePlan(plan.id);
  }

  Future<Plan> findByCode(String code) async {
    await _requireOnline();
    final plan = await _remote
        .findByCode(code.trim().toUpperCase())
        .timeout(_timeout);
    if (plan == null) {
      throw const AppException(
        'No plan found with that code. Check and try again.',
      );
    }
    return plan;
  }

  Future<Plan> join(Plan plan, AppUser user) async {
    await _requireOnline();
    final joined = await _remote
        .join(
          planId: plan.id,
          uid: user.uid,
          name: user.name,
          email: user.email,
        )
        .timeout(_timeout);
    await _markOwnActivity(user.uid, plan.id);
    return joined;
  }

  Future<Plan> joinByCode(String code, AppUser user) async {
    final plan = await findByCode(code);
    await join(plan, user);
    return plan;
  }

  Future<void> leave(Plan plan, AppUser user) async {
    await _requireOnline();
    if (plan.isHost(user.uid)) {
      throw const AppException(
        'Hosts cannot leave. Cancel or delete the plan instead.',
      );
    }
    await _remote
        .removeMember(plan, user.uid, '${user.name} left the plan')
        .timeout(_timeout);
    await _local.removePlan(plan.id);
  }

  Future<void> removeMember(Plan plan, Participant member) async {
    await _requireOnline();
    await _remote
        .removeMember(plan, member.uid, '${member.name} was removed')
        .timeout(_timeout);
    await _markOwnActivity(plan.hostId, plan.id); // only the host removes
  }

  Future<void> addPendingInvite(Plan plan, String email) async {
    await _requireOnline();
    await _remote
        .update(plan.id, {
          'pendingInvites': FieldValue.arrayUnion([email.trim().toLowerCase()]),
        })
        .timeout(_timeout);
  }

  Future<void> removePendingInvite(Plan plan, String email) async {
    await _requireOnline();
    await _remote
        .update(plan.id, {
          'pendingInvites': FieldValue.arrayRemove([email]),
        })
        .timeout(_timeout);
  }

  Future<void> voteForDate(Plan plan, AppUser user, int index) async {
    await _requireOnline();
    await _remote
        .update(plan.id, {
          'dateVotes.${user.uid}': index,
          'lastActivity': '${user.name} voted on a date',
          'lastActivityAt': Timestamp.now(),
        })
        .timeout(_timeout);
    await _markOwnActivity(user.uid, plan.id);
  }

  Future<void> toggleIdeaVote(
    Plan plan,
    AppUser user,
    ActivityIdea idea,
  ) async {
    await _requireOnline();
    final voted = idea.voterIds.contains(user.uid);
    await _remote
        .update(plan.id, {
          'ideas.${idea.id}.voterIds': voted
              ? FieldValue.arrayRemove([user.uid])
              : FieldValue.arrayUnion([user.uid]),
        })
        .timeout(_timeout);
  }

  Future<void> addIdea(Plan plan, AppUser user, String title) async {
    await _requireOnline();
    final id =
        'i${DateTime.now().millisecondsSinceEpoch}${_random.nextInt(99)}';
    final idea = ActivityIdea(
      id: id,
      title: title.trim(),
      byId: user.uid,
      byName: user.name,
      voterIds: [user.uid],
      createdAt: DateTime.now(),
    );
    await _remote
        .update(plan.id, {
          'ideas.$id': idea.toMap(true),
          'lastActivity': '${user.name} suggested ${title.trim()}',
          'lastActivityAt': Timestamp.now(),
        })
        .timeout(_timeout);
    await _markOwnActivity(user.uid, plan.id);
  }

  /// Host closes voting and confirms the winning date.
  Future<void> confirmDate(Plan plan, int index) async {
    await _requireOnline();
    final date = plan.candidateDates[index];
    final now = DateTime.now();
    await _remote
        .update(plan.id, {
          'votingClosed': true,
          'status': PlanStatus.confirmed.name,
          'dateTime': Timestamp.fromDate(date),
          // Remember when voting was closed (shown in the results box).
          'votingClosedAt': Timestamp.fromDate(now),
          'lastActivity': '${plan.title} is confirmed',
          'lastActivityAt': Timestamp.fromDate(now),
          'updatedAt': Timestamp.fromDate(now),
        })
        .timeout(_timeout);
    await _markOwnActivity(plan.hostId, plan.id); // only the host confirms
  }
}
