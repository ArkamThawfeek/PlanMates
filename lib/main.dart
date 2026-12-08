import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'data/datasources/local/local_cache.dart';
import 'data/repositories/auth_repository.dart';
import 'data/datasources/remote/auth_remote_datasource.dart';
import 'data/datasources/remote/user_remote_datasource.dart';
import 'core/connectivity/connectivity_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'viewmodels/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Firestore keeps a local copy of data and queues writes while offline.
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // Hive cache for plans + settings (works offline, even after restart).
  final localCache = await LocalCache.open();

  // Honour "Remember me": sign out if the user unticked it last time.
  await AuthRepository(
    auth: AuthRemoteDataSource(FirebaseAuth.instance),
    users: UserRemoteDataSource(FirebaseFirestore.instance),
    local: localCache,
    connectivity: ConnectivityService(),
  ).applyRememberMe();

  runApp(
    ProviderScope(
      overrides: [localCacheProvider.overrideWithValue(localCache)],
      child: const PlanMatesApp(),
    ),
  );
}
