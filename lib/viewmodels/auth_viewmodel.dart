import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../data/models/app_user.dart';
import 'plans_viewmodel.dart';
import 'providers.dart';

/// The signed-in user stream (null when signed out).
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).watchUser();
});

final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authStateProvider).value;
});

/// Handles sign in / sign up / reset / profile actions.
/// State is the loading/error status of the last action.
final authViewModelProvider = NotifierProvider<AuthViewModel, AsyncValue<void>>(
  AuthViewModel.new,
);

class AuthViewModel extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  bool get rememberMe => ref.read(authRepositoryProvider).rememberMe;
  String? get lastEmail => ref.read(authRepositoryProvider).lastEmail;

  /// Runs [action] and returns a friendly error message, or null on success.
  Future<String?> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    try {
      await action();
      if (ref.mounted) state = const AsyncData(null);
      return null;
    } catch (e, st) {
      if (ref.mounted) state = AsyncError(e, st);
      return friendlyError(e);
    }
  }

  Future<String?> signUp(String name, String email, String password) => _run(
    () => ref
        .read(authRepositoryProvider)
        .signUp(name: name, email: email, password: password),
  );

  Future<String?> signIn(String email, String password, bool rememberMe) =>
      _run(
        () => ref
            .read(authRepositoryProvider)
            .signIn(email: email, password: password, rememberMe: rememberMe),
      );

  Future<String?> resetPassword(String email) =>
      _run(() => ref.read(authRepositoryProvider).sendPasswordReset(email));

  Future<String?> updateName(String name) => _run(() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    final plans = ref.read(myPlansProvider).value ?? const [];
    await ref.read(authRepositoryProvider).updateName(user.uid, name, plans);
  });

  Future<void> signOut() =>
      _run(() => ref.read(authRepositoryProvider).signOut());
}
