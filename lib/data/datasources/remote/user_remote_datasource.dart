import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/app_user.dart';
import '../../models/plan.dart';

/// Reads and writes `users/{uid}` documents.
class UserRemoteDataSource {
  UserRemoteDataSource(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Future<void> createUser(AppUser user) => _users.doc(user.uid).set({
    'name': user.name,
    'email': user.email,
    'createdAt': FieldValue.serverTimestamp(),
  });

  Future<AppUser?> getUser(String uid) async {
    final snap = await _users.doc(uid).get();
    final data = snap.data();
    if (data == null) return null;
    return AppUser(
      uid: uid,
      name: (data['name'] as String?) ?? '',
      email: (data['email'] as String?) ?? '',
      createdAt: readDate(data['createdAt']),
    );
  }

  /// Updates the profile and the user's name inside every plan they belong to.
  Future<void> updateName(String uid, String name, List<Plan> plans) async {
    final batch = _db.batch();
    batch.set(_users.doc(uid), {'name': name}, SetOptions(merge: true));
    for (final p in plans) {
      if (!p.isMember(uid) || p.syncPending) continue;
      batch.update(_db.collection('plans').doc(p.id), {
        'members.$uid.name': name,
        if (p.isHost(uid)) 'hostName': name,
      });
    }
    await batch.commit();
  }
}
