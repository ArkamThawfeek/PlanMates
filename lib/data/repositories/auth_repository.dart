import 'package:firebase_auth/firebase_auth.dart';

import '../../core/connectivity/connectivity_service.dart';
import '../../core/errors/app_exception.dart';
import '../datasources/local/local_cache.dart';
import '../datasources/remote/auth_remote_datasource.dart';
import '../datasources/remote/user_remote_datasource.dart';
import '../models/app_user.dart';
import '../models/plan.dart';

/// Authentication and profile logic.
class AuthRepository {
  AuthRepository({
    required AuthRemoteDataSource auth,
    required UserRemoteDataSource users,
    required LocalCache local,
    required ConnectivityService connectivity,
  }) : _auth = auth,
       _users = users,
       _local = local,
       _connectivity = connectivity;

  final AuthRemoteDataSource _auth;
  final UserRemoteDataSource _users;
  final LocalCache _local;
  final ConnectivityService _connectivity;

  /// Emits the signed-in user (or null). Firebase keeps the session on the
  /// device, which gives us auto-login.
  Stream<AppUser?> watchUser() => _auth.authStateChanges().map(_toAppUser);

  AppUser? _toAppUser(User? user) {
    if (user == null) return null;
    final cached = _local.cachedUser;
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!
        : (cached?.uid == user.uid && cached!.name.isNotEmpty
              ? cached.name
              : (user.email ?? 'Friend').split('@').first);
    final appUser = AppUser(uid: user.uid, name: name, email: user.email ?? '');
    _local.cacheUser(appUser);
    return appUser;
  }

  /// Called once at start-up: if the user unticked "Remember me" last time,
  /// sign them out so they have to log in again.
  Future<void> applyRememberMe() async {
    if (!_local.rememberMe && _auth.currentUser != null) {
      await signOut();
    }
  }

  bool get rememberMe => _local.rememberMe;
  String? get lastEmail => _local.lastEmail;

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!await _connectivity.isOnline()) {
      throw const AppException(
        'You are offline. Creating an account needs an internet connection.',
      );
    }
    final user = await _auth.signUp(email.trim(), password, name.trim());
    final appUser = AppUser(
      uid: user.uid,
      name: name.trim(),
      email: email.trim(),
    );
    await _local.cacheUser(appUser);
    await _local.setRememberMe(true);
    await _users.createUser(appUser);
  }

  Future<void> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (!await _connectivity.isOnline()) {
      throw const AppException(
        'You are offline. Signing in needs an internet connection.',
      );
    }
    await _auth.signIn(email.trim(), password);
    await _local.setRememberMe(rememberMe);
    await _local.setLastEmail(rememberMe ? email.trim() : null);
  }

  Future<void> sendPasswordReset(String email) async {
    if (!await _connectivity.isOnline()) throw AppException.offline;
    await _auth.sendPasswordReset(email.trim());
  }

  Future<void> updateName(String uid, String name, List<Plan> plans) async {
    if (!await _connectivity.isOnline()) throw AppException.offline;
    await _auth.updateDisplayName(name.trim());
    await _users.updateName(uid, name.trim(), plans);
    final cached = _local.cachedUser;
    if (cached != null) {
      await _local.cacheUser(cached.copyWith(name: name.trim()));
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _local.clearPlans();
    await _local.clearUser();
  }
}
