import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../widgets/animated_logo.dart';

/// Animated splash shown after the native splash.
///
/// Plays the logo animation and, at the same time, waits for Firebase to
/// restore the saved session (this works offline because Firebase keeps the
/// session on the device; "remember me" was already applied in main()).
/// When both are done it replaces itself with Home or Sign In using
/// context.go, so the user can never navigate back to the splash.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  final _animationDone = Completer<void>();
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _decideRoute();
  }

  Future<void> _decideRoute() async {
    bool signedIn;
    try {
      // First auth value (cached session or null). The timeout is only a
      // safety net so the app can never get stuck on the splash.
      final user = await ref
          .read(authStateProvider.future)
          .timeout(const Duration(seconds: 6));
      signedIn = user != null;
    } catch (_) {
      signedIn = ref.read(currentUserProvider) != null;
    }
    await _animationDone.future;
    if (!mounted || _navigated) return;
    _navigated = true;
    context.go(signedIn ? Routes.home : Routes.signIn);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // nothing to go back to from the splash
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: AnimatedLogo(
            tagline: 'Make time for your people',
            onCompleted: () {
              if (!_animationDone.isCompleted) _animationDone.complete();
            },
          ),
        ),
      ),
    );
  }
}
