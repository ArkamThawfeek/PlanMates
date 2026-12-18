import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:planmates/app/theme/app_theme.dart';
import 'package:planmates/data/models/plan.dart';
import 'package:planmates/data/models/plan_category.dart';
import 'package:planmates/viewmodels/auth_viewmodel.dart';
import 'package:planmates/viewmodels/plans_viewmodel.dart';
import 'package:planmates/views/screens/auth/sign_up_screen.dart';
import 'package:planmates/views/screens/auth/terms_sheet.dart';
import 'package:planmates/views/screens/plan_details/voting_result_box.dart';
import 'package:planmates/views/screens/shell/main_shell.dart';

/// A small test plan with three candidate dates.
Plan testPlan({
  PlanStatus status = PlanStatus.voting,
  bool votingClosed = false,
  DateTime? deadline,
  Map<String, int> votes = const {},
  DateTime? votingClosedAt,
}) {
  final created = DateTime(2026, 12, 1, 9);
  return Plan(
    id: 'p1',
    title: 'Beach day',
    category: PlanCategory.outdoor,
    coverImage: 'outdoor_1',
    description: '',
    dateTime: DateTime(2026, 12, 14, 9),
    location: 'Beach',
    budget: 0,
    maxParticipants: 20,
    candidateDates: [
      DateTime(2026, 12, 14, 9),
      DateTime(2026, 12, 15, 10),
      DateTime(2026, 12, 16, 11),
    ],
    votingDeadline: deadline,
    votingClosed: votingClosed,
    status: status,
    hostId: 'u0',
    hostName: 'Host',
    inviteCode: 'ABC123',
    isPublic: false,
    members: {
      for (var i = 0; i < 12; i++) 'u$i': Participant(uid: 'u$i', name: 'U$i'),
    },
    pendingInvites: const [],
    dateVotes: votes,
    ideas: const {},
    lastActivity: '',
    lastActivityAt: created,
    createdAt: created,
    updatedAt: created,
    votingClosedAt: votingClosedAt,
  );
}

Widget wrap(Widget child) => MaterialApp(
  theme: AppTheme.dark,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  // ---------------- 1. Android back button ----------------
  group('Back button', () {
    late GoRouter router;
    late bool appClosed;

    Future<void> pumpShell(WidgetTester tester) async {
      appClosed = false;
      // SystemNavigator.pop() is what closes the app on Android.
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.pop') appClosed = true;
          return null;
        },
      );
      GoRoute page(String path) =>
          GoRoute(path: path, builder: (_, _) => Text('page:$path'));
      router = GoRouter(
        initialLocation: '/home',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => MainShell(shell: shell),
            branches: [
              for (final p in [
                '/home',
                '/explore',
                '/create',
                '/plans',
                '/profile',
              ])
                StatefulShellBranch(routes: [page(p)]),
            ],
          ),
          GoRoute(path: '/plan', builder: (_, _) => const Text('page:/plan')),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myPlansProvider.overrideWith((ref) => Stream.value(const [])),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pressBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    String location() =>
        router.routerDelegate.currentConfiguration.uri.toString();

    testWidgets('back from another tab returns to Home, then closes', (
      tester,
    ) async {
      await pumpShell(tester);
      await tester.tap(find.byIcon(LucideIcons.user)); // Profile
      await tester.pumpAndSettle();
      expect(location(), '/profile');

      await pressBack(tester);
      expect(location(), '/home');
      expect(appClosed, isFalse);

      await pressBack(tester);
      expect(appClosed, isTrue);
    });

    testWidgets('back walks through visited tabs in order', (tester) async {
      await pumpShell(tester);
      await tester.tap(find.byIcon(LucideIcons.compass)); // Explore
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.calendarDays)); // Plans
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(LucideIcons.user)); // Profile
      await tester.pumpAndSettle();

      await pressBack(tester);
      expect(location(), '/plans');
      await pressBack(tester);
      expect(location(), '/explore');
      await pressBack(tester);
      expect(location(), '/home');
      expect(appClosed, isFalse);
    });

    testWidgets('tab changed with context.go is also remembered', (
      tester,
    ) async {
      await pumpShell(tester);
      router.go('/plans'); // e.g. "See all" on Home
      await tester.pumpAndSettle();
      router.go('/explore');
      await tester.pumpAndSettle();
      await pressBack(tester);
      expect(location(), '/plans');
      await pressBack(tester);
      expect(location(), '/home');
    });

    testWidgets('pushed pages still pop normally', (tester) async {
      await pumpShell(tester);
      await tester.tap(find.byIcon(LucideIcons.compass));
      await tester.pumpAndSettle();
      router.push('/plan');
      await tester.pumpAndSettle();
      expect(find.text('page:/plan'), findsOneWidget);

      await pressBack(tester);
      expect(location(), '/explore');
      await pressBack(tester);
      expect(location(), '/home');
      expect(appClosed, isFalse);
    });
  });

  // ---------------- 2. Voting results box ----------------
  group('Voting result box', () {
    final now = DateTime(2026, 12, 7, 12);

    test('hidden while voting is open, shown after the deadline', () {
      final open = testPlan(deadline: now.add(const Duration(hours: 1)));
      final ended = testPlan(deadline: now.subtract(const Duration(hours: 1)));
      expect(VotingResultBox.shouldShow(open, now), isFalse);
      expect(VotingResultBox.shouldShow(ended, now), isTrue);
      expect(
        VotingResultBox.shouldShow(
          testPlan(status: PlanStatus.cancelled, votingClosed: true),
          now,
        ),
        isFalse,
      );
    });

    testWidgets('deadline passed: uses the date with the most votes', (
      tester,
    ) async {
      // 12 members voted: 8 for 15 Dec 10:00, 4 for 14 Dec.
      final votes = {for (var i = 0; i < 12; i++) 'u$i': i < 8 ? 1 : 0};
      final plan = testPlan(deadline: DateTime(2026, 12, 6, 18), votes: votes);
      await tester.pumpWidget(wrap(VotingResultBox(plan: plan, now: now)));
      expect(
        find.text(
          'Voting has officially closed! A total of 12 members participated '
          'in the voting. Based on the final results, we have decided to '
          'proceed with the outing on 15 December 2026 at 10:00 AM.',
        ),
        findsOneWidget,
      );
      expect(find.text('6 December 2026 at 6:00 PM'), findsOneWidget);
      expect(find.text('12 of 12 voted'), findsOneWidget);
    });

    testWidgets('organiser closed voting: uses confirmed date + close time', (
      tester,
    ) async {
      final plan = testPlan(
        status: PlanStatus.confirmed,
        votingClosed: true,
        votes: {'u1': 2, 'u2': 2, 'u3': 0},
        votingClosedAt: DateTime(2026, 12, 5, 8, 30),
      ).copyWith(dateTime: DateTime(2026, 12, 16, 11));
      await tester.pumpWidget(wrap(VotingResultBox(plan: plan, now: now)));
      expect(find.textContaining('A total of 3 members'), findsOneWidget);
      expect(
        find.textContaining('on 16 December 2026 at 11:00 AM.'),
        findsOneWidget,
      );
      expect(find.text('5 December 2026 at 8:30 AM'), findsOneWidget);
    });

    test('votingClosedAt survives the local cache round trip', () {
      final plan = testPlan(votingClosedAt: DateTime(2026, 12, 5, 8, 30));
      final copy = Plan.fromMap('p1', plan.toMap(forFirestore: false));
      expect(copy.votingClosedAt, DateTime(2026, 12, 5, 8, 30));
      expect(copy.copyWith(title: 'x').votingClosedAt, isNotNull);
    });
  });

  // ---------------- 3. Terms and Conditions ----------------
  group('Sign up terms', () {
    Future<void> pumpSignUp(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [currentUserProvider.overrideWithValue(null)],
          child: MaterialApp(theme: AppTheme.dark, home: const SignUpScreen()),
        ),
      );
    }

    testWidgets('shows error when terms are not accepted', (tester) async {
      await pumpSignUp(tester);
      expect(
        find.textContaining('I agree to the', findRichText: true),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pump();
      expect(
        find.text(
          'Please accept the Terms and Conditions to create your account.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('link opens terms; "I agree" ticks the box', (tester) async {
      await pumpSignUp(tester);
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      expect(tester.widget<Checkbox>(checkbox).value, isFalse);

      // Tap on the link words inside the rich text.
      final rich = find.textContaining(
        'Terms and Conditions',
        findRichText: true,
      );
      await tester.tapOnText(
        find.textRange.ofSubstring('Terms and Conditions'),
      );
      await tester.pumpAndSettle();
      expect(find.text('1. Acceptance of terms'), findsOneWidget);
      expect(rich, findsWidgets);

      await tester.tap(find.text('I agree'));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    });

    testWidgets('every terms section can be scrolled to and read', (
      tester,
    ) async {
      await pumpSignUp(tester);
      await tester.tapOnText(
        find.textRange.ofSubstring('Terms and Conditions'),
      );
      await tester.pumpAndSettle();

      expect(termsSections.length, 14);
      for (final section in termsSections) {
        await tester.scrollUntilVisible(
          find.text(section.title),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text(section.title), findsOneWidget);
      }
      // The "I agree" button stays visible below the list.
      expect(find.text('I agree'), findsOneWidget);
    });

    testWidgets('unticking the box blocks sign up again', (tester) async {
      await pumpSignUp(tester);
      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox); // tick
      await tester.pump();
      await tester.tap(checkbox); // untick
      await tester.pump();

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pump();
      expect(
        find.text(
          'Please accept the Terms and Conditions to create your account.',
        ),
        findsOneWidget,
      );
    });
  });
}
