import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/plan.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/plan_list_tile.dart';
import '../../widgets/plan_poster_card.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_chip.dart';
import '../plan_details/plan_host_actions.dart';

class MyPlansScreen extends ConsumerStatefulWidget {
  const MyPlansScreen({super.key});

  @override
  ConsumerState<MyPlansScreen> createState() => _MyPlansScreenState();
}

class _MyPlansScreenState extends ConsumerState<MyPlansScreen> {
  final _searchFocus = FocusNode();
  late final _search = TextEditingController(
    text: ref.read(myPlansFilterProvider).query,
  );

  @override
  void dispose() {
    _searchFocus.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(myPlansFilterProvider);
    final plansAsync = ref.watch(filteredMyPlansProvider);
    final counts = ref.watch(planTabCountsProvider);
    final stats = ref.watch(planStatsProvider);
    final allPlans = ref.watch(myPlansProvider).value ?? const <Plan>[];
    final now = DateTime.now();
    final nextUp =
        (allPlans.where((p) => isUpcoming(p, now)).toList()
              ..sort((a, b) => a.dateTime.compareTo(b.dateTime)))
            .firstOrNull;

    String tabLabel(PlanTab t, String name) {
      final c = counts[t] ?? 0;
      return c == 0 && t == PlanTab.cancelled
          ? name
          : '$name ${Fmt.twoDigits(c)}';
    }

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
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR SOCIAL CALENDAR', style: AppText.eyebrow),
                    Text.rich(
                      TextSpan(
                        text: 'My ',
                        children: [
                          TextSpan(
                            text: 'plans.',
                            style: TextStyle(color: AppColors.accent),
                          ),
                        ],
                      ),
                      style: AppText.h1,
                    ),
                  ],
                ),
                CircleIconButton(
                  icon: LucideIcons.search,
                  tooltip: 'Search',
                  onPressed: () => _searchFocus.requestFocus(),
                ),
              ],
            ),
            const SizedBox(height: 23),
            SearchField(
              hint: 'Search your plans...',
              focusNode: _searchFocus,
              controller: _search,
              onChanged: ref.read(myPlansFilterProvider.notifier).setQuery,
            ),
            const SizedBox(height: 14),
            PillTabs(
              labels: [
                tabLabel(PlanTab.all, 'All'),
                tabLabel(PlanTab.upcoming, 'Upcoming'),
                tabLabel(PlanTab.completed, 'Completed'),
                tabLabel(PlanTab.cancelled, 'Cancelled'),
              ],
              selectedIndex: filter.tab.index,
              onSelected: (i) => ref
                  .read(myPlansFilterProvider.notifier)
                  .setTab(PlanTab.values[i]),
            ),
            const SizedBox(height: 17),
            if (nextUp != null &&
                filter.query.isEmpty &&
                (filter.tab == PlanTab.all || filter.tab == PlanTab.upcoming))
              _NextUpCard(plan: nextUp, now: now),
            SectionHeader(
              title: 'All activities',
              action: '＋ New plan',
              onAction: () => context.go(Routes.create),
            ),
            ...plansAsync.when(
              loading: () => [const LoadingState()],
              error: (e, _) => [
                ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(myPlansProvider),
                ),
              ],
              data: (plans) => plans.isEmpty
                  ? [
                      EmptyState(
                        compact: true,
                        icon: LucideIcons.calendarDays,
                        title: filter.query.isNotEmpty
                            ? 'No matching plans'
                            : 'Nothing here yet',
                        message: filter.query.isNotEmpty
                            ? 'Try a different search.'
                            : 'Plans you create or join will show up here.',
                        actionLabel: filter.query.isEmpty
                            ? 'Create a plan'
                            : null,
                        onAction: () => context.go(Routes.create),
                      ),
                    ]
                  : [
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                        child: Column(
                          children: [
                            for (final (i, p) in plans.indexed) ...[
                              if (i > 0) const Divider(height: 1),
                              GestureDetector(
                                onLongPress: () =>
                                    showPlanMenu(context, ref, p),
                                child: PlanListTile(
                                  plan: p,
                                  onTap: () => context.push(Routes.plan(p.id)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      StatusChip(plan: p),
                                      IconButton(
                                        tooltip: 'Actions',
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () =>
                                            showPlanMenu(context, ref, p),
                                        icon: const Icon(
                                          LucideIcons.ellipsisVertical,
                                          size: 17,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
            ),
            const SectionHeader(title: 'Your activity'),
            Row(
              children: [
                Expanded(
                  child: StatCard(value: stats.total, label: 'Total plans'),
                ),
                const SizedBox(width: 8),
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
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NextUpCard extends StatelessWidget {
  const _NextUpCard({required this.plan, required this.now});
  final Plan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => context.push(Routes.plan(plan.id)),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AppChip('NEXT UP', tone: ChipTone.accent),
              Text(Fmt.relativeDay(plan.dateTime, now), style: AppText.small),
            ],
          ),
          const SizedBox(height: 10),
          PlanPosterCard(
            plan: plan,
            height: 135,
            showDateChip: false,
            subtitle: '${Fmt.dayTime(plan.dateTime)} · ${plan.location}',
            onTap: () => context.push(Routes.plan(plan.id)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              AvatarStack(
                initials: plan.participants
                    .map((p) => Fmt.initials(p.name))
                    .toList(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${plan.memberCount} going', style: AppText.small),
              ),
              StatusChip(plan: plan),
            ],
          ),
        ],
      ),
    );
  }
}
