import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_exception.dart';
import '../../models/plan.dart';

/// Result of a plans query plus whether it came from Firestore's local cache.
class RemotePlans {
  const RemotePlans(this.plans, {required this.fromCache});
  final List<Plan> plans;
  final bool fromCache;
}

/// All Cloud Firestore access for plans (`plans/{id}`).
class PlanRemoteDataSource {
  PlanRemoteDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _plans =>
      _db.collection('plans');

  String newId() => _plans.doc().id;

  // ---------------- Reads (GET) ----------------

  Stream<RemotePlans> watchMyPlans(String uid) => _plans
      .where('memberIds', arrayContains: uid)
      .snapshots(includeMetadataChanges: true)
      .map(
        (s) => RemotePlans(
          s.docs.map((d) => Plan.fromMap(d.id, d.data())).toList(),
          fromCache: s.metadata.isFromCache,
        ),
      );

  Stream<Plan?> watchPlan(String id) => _plans.doc(id).snapshots().map((s) {
    final data = s.data();
    return data == null ? null : Plan.fromMap(s.id, data);
  });

  Stream<List<Plan>> watchPublicPlans() => _plans
      .where('isPublic', isEqualTo: true)
      .limit(60)
      .snapshots()
      .map((s) => s.docs.map((d) => Plan.fromMap(d.id, d.data())).toList());

  Future<Plan?> getFromServer(String id) async {
    final snap = await _plans
        .doc(id)
        .get(const GetOptions(source: Source.server));
    final data = snap.data();
    return data == null ? null : Plan.fromMap(snap.id, data);
  }

  Future<Plan?> findByCode(String code) async {
    final q = await _plans
        .where('inviteCode', isEqualTo: code)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    if (q.docs.isEmpty) return null;
    final d = q.docs.first;
    return Plan.fromMap(d.id, d.data());
  }

  Future<bool> codeExists(String code) async =>
      (await findByCode(code)) != null;

  // ---------------- Writes (POST / PUT / DELETE) ----------------

  Future<void> create(Plan plan) => _plans.doc(plan.id).set(plan.toMap());

  Future<void> update(String id, Map<String, dynamic> fields) =>
      _plans.doc(id).update(fields);

  Future<void> delete(String id) => _plans.doc(id).delete();

  /// Adds a user to a plan. Runs in a transaction so the group size limit is
  /// respected even when two friends join at the same time.
  Future<Plan> join({
    required String planId,
    required String uid,
    required String name,
    required String email,
  }) {
    return _db.runTransaction((tx) async {
      final ref = _plans.doc(planId);
      final snap = await tx.get(ref);
      final data = snap.data();
      if (data == null) throw const AppException('This plan no longer exists.');
      final plan = Plan.fromMap(snap.id, data);
      if (plan.isMember(uid)) {
        throw const AppException('You are already part of this plan.');
      }
      if (plan.status == PlanStatus.cancelled ||
          plan.status == PlanStatus.completed) {
        throw AppException('This plan is ${plan.status.label.toLowerCase()}.');
      }
      if (plan.isFull) {
        throw const AppException('Sorry, this plan is already full.');
      }

      final now = DateTime.now();
      tx.update(ref, {
        'members.$uid': {'name': name, 'joinedAt': Timestamp.fromDate(now)},
        'memberIds': FieldValue.arrayUnion([uid]),
        'pendingInvites': FieldValue.arrayRemove([email.toLowerCase()]),
        'lastActivity': '$name joined the plan',
        'lastActivityAt': Timestamp.fromDate(now),
      });
      return plan;
    });
  }

  Future<void> removeMember(Plan plan, String uid, String activity) {
    return update(plan.id, {
      'members.$uid': FieldValue.delete(),
      'memberIds': FieldValue.arrayRemove([uid]),
      'dateVotes.$uid': FieldValue.delete(),
      for (final idea in plan.ideas.values)
        if (idea.voterIds.contains(uid))
          'ideas.${idea.id}.voterIds': FieldValue.arrayRemove([uid]),
      'lastActivity': activity,
      'lastActivityAt': Timestamp.now(),
    });
  }
}
