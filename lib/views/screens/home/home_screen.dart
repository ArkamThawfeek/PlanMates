import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/plan.dart';
import '../../../data/models/plan_category.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/notifications_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../../viewmodels/providers.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/join_code_sheet.dart';
import '../../widgets/plan_list_tile.dart';
import '../../widgets/plan_poster_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_chip.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final data = ref.watch(homeDataProvider);
    final category = ref.watch(homeCategoryProvider);
    final stats = ref.watch(planStatsProvider);
    final categories = [null, ...PlanCategory.values];

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async => ref.invalidate(myPlansProvider),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, kNavClearance),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MenuButton(onTap: () => _showMenu(context)),
                _NotificationBell(
                  count: ref.watch(unreadNotificationCountProvider),
                  onPressed: () => _showActivity(context, ref),
                ),
              ],
            ),
            const SizedBox(height: 23),
            const BrandWordmark(),
            const SizedBox(height: 12),
            Text(
              'Hello, ${Fmt.firstName(user?.name ?? '')} 👋',
              style: AppText.h2,
            ),
            const SizedBox(height: 4),
            const Text(
              'Find your next plan and make it happen...',
              style: AppText.body,
            ),
            const SizedBox(height: 19),
            PillTabs(
              labels: categories.map((c) => c?.label ?? 'All').toList(),
              selectedIndex: categories.indexOf(category),
              onSelected: (i) =>
                  ref.read(homeCategoryProvider.notifier).select(categories[i]),
            ),
            const SizedBox(height: 19),
            ...data.when(
              loading: () => [const LoadingState()],
              error: (e, _) => [
                ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(myPlansProvider),
                ),
              ],
              data: (home) => _content(context, ref, home, stats),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    HomeData home,
    PlanStats stats,
  ) {
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    return [
      _CrewBanner(stats: stats, friendInitials: home.friendInitials),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: _QuickAction(
              icon: LucideIcons.plus,
              label: 'Create plan',
              primary: true,
              onTap: () => context.go(Routes.create),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickAction(
              icon: LucideIcons.ticket,
              label: 'Join with code',
              onTap: () => showJoinWithCodeSheet(context),
            ),
          ),
        ],
      ),
      SectionHeader(
        title: 'Upcoming plans',
        action: 'See all →',
        onAction: () {
          ref.read(myPlansFilterProvider.notifier).setTab(PlanTab.upcoming);
          context.go(Routes.plans);
        },
      ),
      if (home.upcoming.isEmpty)
        EmptyState(
          compact: true,
          icon: LucideIcons.calendarDays,
          title: 'No upcoming plans',
          message: 'Start something fun or join a friend with their code.',
          actionLabel: 'Create a plan',
          onAction: () => context.go(Routes.create),
        )
      else ...[
        PlanPosterCard(
          plan: home.upcoming.first,
          onTap: () => context.push(Routes.plan(home.upcoming.first.id)),
        ),
        for (final p in home.upcoming.skip(1).take(3))
          PlanListTile(
            plan: p,
            subtitle: '${Fmt.relativeDay(p.dateTime, now)} · ${p.location}',
            onTap: () => context.push(Routes.plan(p.id)),
          ),
      ],
      if (home.needsVote.isNotEmpty) ...[
        const SectionHeader(title: 'Needs your vote'),
        for (final p in home.needsVote)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              flat: true,
              padding: const EdgeInsets.all(13),
              onTap: () => context.push(Routes.vote(p.id)),
              child: Row(
                children: [
                  const RoundIcon(icon: LucideIcons.squareCheckBig),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: AppText.h3),
                        Text(
                          'Choose the best date for everyone',
                          style: AppText.body.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const AppChip('Vote', tone: ChipTone.accent),
                ],
              ),
            ),
          ),
      ],
      const SectionHeader(title: 'Your activity'),
      Row(
        children: [
          Expanded(
            child: StatCard(
              value: stats.upcoming,
              label: 'Upcoming',
              highlight: true,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: StatCard(value: stats.completed, label: 'Completed'),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: StatCard(value: stats.hosted, label: 'Hosted'),
          ),
        ],
      ),
      const SectionHeader(title: 'Recent activity'),
      if (home.recent.isEmpty)
        const Text(
          'Nothing yet. Activity from your plans will appear here.',
          style: AppText.body,
        )
      else
        for (final p in home.recent) _ActivityRow(plan: p, now: now),
    ];
  }

  void _showMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) {
        Widget item(IconData icon, String label, VoidCallback onTap) =>
            ListTile(
              leading: Icon(icon, size: 20, color: AppColors.lavender),
              title: Text(label, style: AppText.title.copyWith(fontSize: 14)),
              onTap: () {
                Navigator.pop(sheet);
                onTap();
              },
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              item(
                LucideIcons.plus,
                'Create a plan',
                () => context.go(Routes.create),
              ),
              item(
                LucideIcons.ticket,
                'Join with code',
                () => showJoinWithCodeSheet(context),
              ),
              item(
                LucideIcons.compass,
                'Explore plans',
                () => context.go(Routes.explore),
              ),
              item(
                LucideIcons.calendarDays,
                'My plans',
                () => context.go(Routes.plans),
              ),
              item(
                LucideIcons.user,
                'Profile',
                () => context.go(Routes.profile),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _showActivity(BuildContext context, WidgetRef ref) {
    final plans = [...(ref.read(myPlansProvider).value ?? const <Plan>[])]
      ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    final now = DateTime.now();

    // Remember which ones were unread (to highlight them), then mark all as
    // read so the badge on the bell disappears.
    final Set<String> unreadIds = {};
    for (final plan in ref.read(unreadNotificationsProvider)) {
      unreadIds.add(plan.id);
    }
    markAllNotificationsRead(ref);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            const Text('Activity', style: AppText.h2),
            const SizedBox(height: 8),
            if (plans.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text('No activity yet.', style: AppText.body),
              ),
            for (final p in plans.take(15))
              InkWell(
                onTap: () {
                  Navigator.pop(sheet);
                  context.push(Routes.plan(p.id));
                },
                child: _ActivityRow(
                  plan: p,
                  now: now,
                  unread: unreadIds.contains(p.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    shape: const StadiumBorder(side: BorderSide(color: Color(0xFF3A3A3A))),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: const SizedBox(
        height: 38,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.menu, size: 16, color: Color(0xFFDDDDDD)),
              SizedBox(width: 9),
              Text(
                'Menu',
                style: TextStyle(fontSize: 11, color: Color(0xFFDDDDDD)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CrewBanner extends StatelessWidget {
  const _CrewBanner({required this.stats, required this.friendInitials});
  final PlanStats stats;
  final List<String> friendInitials;

  @override
  Widget build(BuildContext context) {
    final active = stats.upcoming;
    return FeatureBanner(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppChip('YOUR CREW', tone: ChipTone.accent),
              Text(
                '✦ $active active ${active == 1 ? 'plan' : 'plans'}',
                style: AppText.small,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const GradientText(
            'Good times\nstart together.',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Make the plan. Bring the people.',
            style: AppText.body.copyWith(color: const Color(0xFFC2A6C6)),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              friendInitials.isEmpty
                  ? Text('Invite friends to get started', style: AppText.small)
                  : AvatarStack(
                      initials: friendInitials,
                      borderColor: const Color(0xFF1D1640),
                    ),
              AppChip(
                '${stats.friends} ${stats.friends == 1 ? 'friend' : 'friends'}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? AppColors.selectedBg : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: primary ? AppColors.accent : AppColors.borderStrong,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 46,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: primary ? AppColors.lavender : AppColors.text,
              ),
              const SizedBox(width: 8),
              Text(label, style: AppText.title.copyWith(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({
    required this.plan,
    required this.now,
    this.unread = false,
  });
  final Plan plan;
  final DateTime now;

  /// Shows a small purple dot for activity the user had not seen yet.
  final bool unread;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const RoundIcon(
            icon: LucideIcons.sparkles,
            color: AppColors.lavender,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.lastActivity.isEmpty ? plan.title : plan.lastActivity,
                  style: AppText.title.copyWith(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${plan.title} · ${Fmt.ago(plan.lastActivityAt, now)}',
                  style: AppText.body.copyWith(fontSize: 11),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (unread)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(left: 8),
              decoration: const BoxDecoration(
                color: AppColors.accent,
                shape: BoxShape.circle,
              ),
            ),
        ],
      ),
    );
  }
}

/// Bell button with a red badge showing the number of unread notifications.
/// The badge is hidden when there is nothing unread.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleIconButton(
          icon: LucideIcons.bell,
          tooltip: count == 0 ? 'Activity' : 'Activity ($count unread)',
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 19),
                height: 19,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.danger,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.background, width: 2),
                ),
                child: Text(
                  count > 9 ? '9+' : '$count',
                  style: const TextStyle(
                    fontFamily: AppText.font,
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
