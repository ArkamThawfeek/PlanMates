import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/connectivity/connectivity_service.dart';
import '../data/datasources/local/local_cache.dart';
import '../data/datasources/remote/auth_remote_datasource.dart';
import '../data/datasources/remote/plan_remote_datasource.dart';
import '../data/datasources/remote/user_remote_datasource.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/plan_repository.dart';

/// Dependency providers. [localCacheProvider] is overridden in main() after
/// Hive has been opened.
final localCacheProvider = Provider<LocalCache>(
  (ref) => throw UnimplementedError('LocalCache is created in main()'),
);

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => ConnectivityService(),
);

final _firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    auth: AuthRemoteDataSource(FirebaseAuth.instance),
    users: UserRemoteDataSource(ref.watch(_firestoreProvider)),
    local: ref.watch(localCacheProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(
    remote: PlanRemoteDataSource(ref.watch(_firestoreProvider)),
    local: ref.watch(localCacheProvider),
    connectivity: ref.watch(connectivityServiceProvider),
  );
});

/// Ticks every 30 seconds so countdowns and "x min ago" labels stay fresh.
final nowProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now());
});
