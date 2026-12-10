import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/plan.dart';
import '../data/models/plan_category.dart';
import 'auth_viewmodel.dart';
import 'providers.dart';

/// All plans the signed-in user belongs to (cache first, then live).
final myPlansProvider = StreamProvider<List<Plan>>((ref) {
  // Watch only the uid so token refreshes don't re-subscribe the listener.
  final uid = ref.watch(currentUserProvider.select((u) => u?.uid));
  if (uid == null) return Stream.value(const []);
  return ref.watch(planRepositoryProvider).watchMyPlans(uid);
});

/// A single plan: from my plans if I am a member, otherwise live from Firestore.
final planByIdProvider = StreamProvider.family<Plan?, String>((ref, id) {
  final mine = ref.watch(myPlansProvider).value;
  final found = mine?.where((p) => p.id == id).firstOrNull;
  if (found != null) return Stream.value(found);
  return ref.watch(planRepositoryProvider).watchPlan(id);
});

/// Statistics shared by Home, My Plans and Profile.
class PlanStats {
  const PlanStats({
    required this.total,
    required this.upcoming,
    required this.completed,
    required this.hosted,
    required this.friends,
  });
  final int total;
  final int upcoming;
  final int completed;
  final int hosted;
  final int friends;
}

bool isUpcoming(Plan p, DateTime now) =>
    p.isActive && !p.dateTime.isBefore(now.subtract(const Duration(hours: 6)));

final planStatsProvider = Provider<PlanStats>((ref) {
  final plans = ref.watch(myPlansProvider).value ?? const [];
  final uid = ref.watch(currentUserProvider)?.uid;
  final now = DateTime.now();
  final friends = <String>{for (final p in plans) ...p.memberIds}..remove(uid);
  return PlanStats(
    total: plans.length,
    upcoming: plans.where((p) => isUpcoming(p, now)).length,
    completed: plans.where((p) => p.status == PlanStatus.completed).length,
    hosted: plans.where((p) => p.isHost(uid)).length,
    friends: friends.length,
  );
});

// ---------------- Home ----------------

/// Selected category pill on Home (null = All).
final homeCategoryProvider = NotifierProvider<HomeCategory, PlanCategory?>(
  HomeCategory.new,
);

class HomeCategory extends Notifier<PlanCategory?> {
  @override
  PlanCategory? build() => null;
  void select(PlanCategory? c) => state = c;
}

class HomeData {
  const HomeData({
    required this.upcoming,
    required this.needsVote,
    required this.recent,
    required this.friendInitials,
  });
  final List<Plan> upcoming;
  final List<Plan> needsVote;
  final List<Plan> recent;
  final List<String> friendInitials;
}

final homeDataProvider = Provider<AsyncValue<HomeData>>((ref) {
  final plansAsync = ref.watch(myPlansProvider);
  final category = ref.watch(homeCategoryProvider);
  final user = ref.watch(currentUserProvider);
  final now = ref.watch(nowProvider).value ?? DateTime.now();

  return plansAsync.whenData((all) {
    final plans = category == null
        ? all
        : all.where((p) => p.category == category).toList();
    final upcoming = plans.where((p) => isUpcoming(p, now)).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    final needsVote = plans
        .where((p) => p.isVotingOpen(now) && !p.hasVoted(user?.uid))
        .toList();
    final recent = [...plans]
      ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    final names = <String, String>{};
    for (final p in all) {
      for (final m in p.participants) {
        if (m.uid != user?.uid) names[m.uid] = m.name;
      }
    }
    return HomeData(
      upcoming: upcoming,
      needsVote: needsVote,
      recent: recent.where((p) => p.lastActivity.isNotEmpty).take(4).toList(),
      friendInitials: names.values
          .map((n) => n.isEmpty ? '?' : n[0].toUpperCase())
          .toList(),
    );
  });
});

// ---------------- My Plans ----------------

enum PlanTab { all, upcoming, completed, cancelled }

class MyPlansFilter {
  const MyPlansFilter({this.tab = PlanTab.all, this.query = ''});
  final PlanTab tab;
  final String query;
}

final myPlansFilterProvider =
    NotifierProvider<MyPlansFilterNotifier, MyPlansFilter>(
      MyPlansFilterNotifier.new,
    );

class MyPlansFilterNotifier extends Notifier<MyPlansFilter> {
  @override
  MyPlansFilter build() => const MyPlansFilter();
  void setTab(PlanTab tab) =>
      state = MyPlansFilter(tab: tab, query: state.query);
  void setQuery(String q) => state = MyPlansFilter(tab: state.tab, query: q);
}

bool matchesQuery(Plan p, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  return p.title.toLowerCase().contains(q) ||
      p.location.toLowerCase().contains(q) ||
      p.category.label.toLowerCase().contains(q);
}

/// Plans for the My Plans list after tab + search filtering.
final filteredMyPlansProvider = Provider<AsyncValue<List<Plan>>>((ref) {
  final filter = ref.watch(myPlansFilterProvider);
  final now = DateTime.now();
  return ref.watch(myPlansProvider).whenData((plans) {
    final list =
        plans.where((p) {
          if (!matchesQuery(p, filter.query)) return false;
          switch (filter.tab) {
            case PlanTab.all:
              return true;
            case PlanTab.upcoming:
              return isUpcoming(p, now);
            case PlanTab.completed:
              return p.status == PlanStatus.completed;
            case PlanTab.cancelled:
              return p.status == PlanStatus.cancelled;
          }
        }).toList()..sort((a, b) {
          final au = isUpcoming(a, now), bu = isUpcoming(b, now);
          if (au != bu) return au ? -1 : 1;
          return au
              ? a.dateTime.compareTo(b.dateTime)
              : b.dateTime.compareTo(a.dateTime);
        });
    return list;
  });
});

/// Count per tab for the pill labels.
final planTabCountsProvider = Provider<Map<PlanTab, int>>((ref) {
  final plans = ref.watch(myPlansProvider).value ?? const [];
  final now = DateTime.now();
  return {
    PlanTab.all: plans.length,
    PlanTab.upcoming: plans.where((p) => isUpcoming(p, now)).length,
    PlanTab.completed: plans
        .where((p) => p.status == PlanStatus.completed)
        .length,
    PlanTab.cancelled: plans
        .where((p) => p.status == PlanStatus.cancelled)
        .length,
  };
});

// ---------------- Explore ----------------

class ExploreFilter {
  const ExploreFilter({this.query = '', this.category});
  final String query;
  final PlanCategory? category;
}

final exploreFilterProvider =
    NotifierProvider<ExploreFilterNotifier, ExploreFilter>(
      ExploreFilterNotifier.new,
    );

class ExploreFilterNotifier extends Notifier<ExploreFilter> {
  @override
  ExploreFilter build() => const ExploreFilter();
  void setQuery(String q) =>
      state = ExploreFilter(query: q, category: state.category);
  void setCategory(PlanCategory? c) =>
      state = ExploreFilter(query: state.query, category: c);
}

final _publicPlansProvider = StreamProvider<List<Plan>>((ref) {
  return ref.watch(planRepositoryProvider).watchPublicPlans();
});

/// Open public plans the user has not joined, filtered by search + category.
final explorePlansProvider = Provider<AsyncValue<List<Plan>>>((ref) {
  final filter = ref.watch(exploreFilterProvider);
  final uid = ref.watch(currentUserProvider)?.uid;
  final now = DateTime.now();
  return ref.watch(_publicPlansProvider).whenData((plans) {
    return plans
        .where(
          (p) =>
              !p.isMember(uid) &&
              isUpcoming(p, now) &&
              !p.isFull &&
              (filter.category == null || p.category == filter.category) &&
              matchesQuery(p, filter.query),
        )
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  });
});

/// My own plans that match the Explore search box.
final exploreMyMatchesProvider = Provider<List<Plan>>((ref) {
  final filter = ref.watch(exploreFilterProvider);
  if (filter.query.trim().isEmpty) return const [];
  final plans = ref.watch(myPlansProvider).value ?? const [];
  return plans
      .where(
        (p) =>
            matchesQuery(p, filter.query) &&
            (filter.category == null || p.category == filter.category),
      )
      .toList();
});
