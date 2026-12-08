import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../viewmodels/auth_viewmodel.dart';
import '../../views/screens/auth/sign_in_screen.dart';
import '../../views/screens/auth/sign_up_screen.dart';
import '../../views/screens/explore/explore_screen.dart';
import '../../views/screens/home/home_screen.dart';
import '../../views/screens/invite/invite_screen.dart';
import '../../views/screens/my_plans/my_plans_screen.dart';
import '../../views/screens/plan_details/plan_details_screen.dart';
import '../../views/screens/plan_form/plan_form_screen.dart';
import '../../views/screens/profile/profile_screen.dart';
import '../../views/screens/shell/main_shell.dart';
import '../../views/screens/splash/splash_screen.dart';
import '../../views/screens/voting/voting_screen.dart';

class Routes {
  Routes._();
  static const splash = '/splash';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const home = '/home';
  static const explore = '/explore';
  static const create = '/create';
  static const plans = '/plans';
  static const profile = '/profile';

  static String plan(String id) => '/plan/$id';
  static String editPlan(String id) => '/plan/$id/edit';
  static String invite(String id) => '/plan/$id/invite';
  static String vote(String id) => '/plan/$id/vote';
}

final _rootKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the auth state changes.
  final authChanges = ValueNotifier<int>(0);
  ref.listen(authStateProvider, (_, _) => authChanges.value++);
  ref.onDispose(authChanges.dispose);

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    refreshListenable: authChanges,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loc = state.matchedLocation;
      final onAuthPage = loc == Routes.signIn || loc == Routes.signUp;

      // The splash plays its animation and then navigates by itself.
      if (loc == Routes.splash) return null;
      if (auth.isLoading && !auth.hasValue) return Routes.splash;
      final signedIn = auth.value != null;
      if (!signedIn) return onAuthPage ? null : Routes.signIn;
      if (onAuthPage) return Routes.home;
      return null;
    },
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.signIn, builder: (_, _) => const SignInScreen()),
      GoRoute(path: Routes.signUp, builder: (_, _) => const SignUpScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.explore,
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.create,
                builder: (_, _) => const PlanFormScreen(planId: null),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.plans,
                builder: (_, _) => const MyPlansScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.profile,
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/plan/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => PlanDetailsScreen(planId: s.pathParameters['id']!),
        routes: [
          GoRoute(
            path: 'edit',
            parentNavigatorKey: _rootKey,
            builder: (_, s) => PlanFormScreen(planId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'invite',
            parentNavigatorKey: _rootKey,
            builder: (_, s) => InviteScreen(planId: s.pathParameters['id']!),
          ),
          GoRoute(
            path: 'vote',
            parentNavigatorKey: _rootKey,
            builder: (_, s) => VotingScreen(planId: s.pathParameters['id']!),
          ),
        ],
      ),
    ],
  );
});
