import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/plan_category.dart';
import '../../../viewmodels/connectivity_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/join_code_sheet.dart';
import '../../widgets/plan_list_tile.dart';
import '../../widgets/status_chip.dart';

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(exploreFilterProvider);
    final explore = ref.watch(explorePlansProvider);
    final myMatches = ref.watch(exploreMyMatchesProvider);
    final offline = ref.watch(isOnlineProvider).value == false;
    final categories = [null, ...PlanCategory.values];

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 17, 20, kNavClearance),
        children: [
          const Text('DISCOVER SOMETHING NEW', style: AppText.eyebrow),
          const Text.rich(
            TextSpan(
              text: 'Explore ',
              children: [
                TextSpan(
                  text: 'plans.',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
            style: AppText.h1,
          ),
          const SizedBox(height: 18),
          SearchField(
            hint: 'Search by name, place or category...',
            onChanged: ref.read(exploreFilterProvider.notifier).setQuery,
          ),
          const SizedBox(height: 14),
          FeatureBanner(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AppChip('INVITE CODE', tone: ChipTone.accent),
                      const SizedBox(height: 10),
                      const Text(
                        'Got a code from a friend?',
                        style: AppText.h3,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Join their plan in seconds.',
                        style: AppText.body.copyWith(
                          color: const Color(0xFFC2A6C6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 110,
                  child: GradientButton(
                    label: 'Join',
                    icon: LucideIcons.ticket,
                    height: 44,
                    onPressed: () => showJoinWithCodeSheet(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PillTabs(
            labels: categories.map((c) => c?.label ?? 'All').toList(),
            selectedIndex: categories.indexOf(filter.category),
            onSelected: (i) => ref
                .read(exploreFilterProvider.notifier)
                .setCategory(categories[i]),
          ),
          if (myMatches.isNotEmpty) ...[
            const SectionHeader(title: 'From your plans'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  for (final p in myMatches)
                    PlanListTile(
                      plan: p,
                      onTap: () => context.push(Routes.plan(p.id)),
                    ),
                ],
              ),
            ),
          ],
          const SectionHeader(title: 'Open plans near you'),
          ...explore.when(
            loading: () => [const LoadingState()],
            error: (e, _) => [
              offline
                  ? const EmptyState(
                      compact: true,
                      icon: LucideIcons.wifiOff,
                      title: 'Explore needs internet',
                      message:
                          'Connect to the internet to discover open plans.',
                    )
                  : ErrorState(
                      error: e,
                      onRetry: () => ref.invalidate(explorePlansProvider),
                    ),
            ],
            data: (plans) => plans.isEmpty
                ? [
                    EmptyState(
                      compact: true,
                      icon: offline ? LucideIcons.wifiOff : LucideIcons.compass,
                      title: offline
                          ? 'You are offline'
                          : 'No open plans found',
                      message: offline
                          ? 'Connect to the internet to discover open plans.'
                          : 'Try another search, or create a plan and show it on Explore.',
                    ),
                  ]
                : [
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          for (final p in plans)
                            PlanListTile(
                              plan: p,
                              subtitle:
                                  '${Fmt.shortDate(p.dateTime)} · ${p.location} · by ${p.hostName}',
                              trailing: AppChip(
                                '${p.spotsLeft} ${p.spotsLeft == 1 ? 'spot' : 'spots'}',
                                tone: ChipTone.green,
                              ),
                              onTap: () => context.push(Routes.plan(p.id)),
                            ),
                        ],
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}
