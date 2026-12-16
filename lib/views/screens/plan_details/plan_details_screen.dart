import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/plan.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/plan_actions_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../../viewmodels/providers.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/plan_poster_card.dart';
import '../../widgets/status_chip.dart';
import 'plan_host_actions.dart';
import 'voting_result_box.dart';

class PlanDetailsScreen extends ConsumerWidget {
  const PlanDetailsScreen({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(planByIdProvider(planId));

    return Scaffold(
      body: SafeArea(
        child: planAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                ScreenHeader(title: 'Plan details'),
                LoadingState(),
              ],
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const ScreenHeader(title: 'Plan details'),
                ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(planByIdProvider(planId)),
                ),
              ],
            ),
          ),
          data: (plan) => plan == null
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      ScreenHeader(title: 'Plan details'),
                      EmptyState(
                        icon: LucideIcons.calendarX,
                        title: 'Plan not found',
                        message:
                            'This plan may have been deleted or you were removed from it.',
                      ),
                    ],
                  ),
                )
              : _Details(plan: plan),
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final busy = ref.watch(planActionsProvider);
    final isHost = plan.isHost(user?.uid);
    final isMember = plan.isMember(user?.uid);
    final votingOpen = plan.isVotingOpen(now);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 40),
      children: [
        ScreenHeader(
          title: 'Plan details',
          subtitle: isHost
              ? 'You are hosting'
              : (isMember ? 'You are going' : 'Open plan'),
          trailing: isMember
              ? CircleIconButton(
                  icon: LucideIcons.ellipsis,
                  tooltip: 'More',
                  onPressed: () => showPlanMenu(context, ref, plan),
                )
              : null,
        ),
        PlanPosterCard(plan: plan, height: 170),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            StatusChip(plan: plan),
            AppChip(plan.category.label, icon: plan.category.icon),
            if (plan.isPublic)
              const AppChip('On Explore', icon: LucideIcons.compass),
            if (plan.isFull) const AppChip('Full', tone: ChipTone.red),
          ],
        ),
        if (plan.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            plan.description,
            style: AppText.body.copyWith(
              fontSize: 13,
              color: const Color(0xFFBBBBBB),
            ),
          ),
        ],
        // Final voting results (shown automatically once voting is over).
        if (VotingResultBox.shouldShow(plan, now)) ...[
          const SizedBox(height: 16),
          VotingResultBox(plan: plan, now: now),
        ],
        const SectionHeader(title: 'Details'),
        AppCard(
          child: Column(
            children: [
              _InfoRow(
                icon: LucideIcons.calendarDays,
                label: plan.status == PlanStatus.voting
                    ? 'Proposed date'
                    : 'Date',
                value:
                    '${Fmt.fullDate(plan.dateTime)} · ${Fmt.time(plan.dateTime)}',
              ),
              _InfoRow(
                icon: LucideIcons.mapPin,
                label: 'Location',
                value: plan.location,
              ),
              _InfoRow(
                icon: LucideIcons.wallet,
                label: 'Budget per person',
                value: Fmt.money(plan.budget),
              ),
              _InfoRow(
                icon: LucideIcons.users,
                label: 'Group',
                value:
                    '${plan.memberCount} of ${plan.maxParticipants} · '
                    '${plan.spotsLeft} ${plan.spotsLeft == 1 ? 'spot' : 'spots'} left',
              ),
              _InfoRow(
                icon: LucideIcons.crown,
                label: 'Host',
                value: plan.hostName,
              ),
              if (isMember)
                _InfoRow(
                  icon: LucideIcons.ticket,
                  label: 'Invite code',
                  value: plan.inviteCode,
                  last: true,
                ),
            ],
          ),
        ),
        SectionHeader(
          title: 'Voting',
          action: isMember && plan.candidateDates.isNotEmpty
              ? 'Open voting →'
              : null,
          onAction: () => context.push(Routes.vote(plan.id)),
        ),
        _VotingSummary(plan: plan, now: now),
        SectionHeader(
          title: 'Who is going',
          action: '${plan.memberCount} going',
          onAction: isMember
              ? () => context.push(Routes.invite(plan.id))
              : null,
        ),
        AppCard(
          child: Column(
            children: [
              for (final (i, p) in plan.participants.indexed)
                Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                  child: Row(
                    children: [
                      Avatar(
                        name: p.name,
                        size: 32,
                        colorSeed: p.uid == plan.hostId ? null : i,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          p.uid == user?.uid ? '${p.name} (you)' : p.name,
                          style: AppText.title,
                        ),
                      ),
                      if (p.uid == plan.hostId)
                        const AppChip('Host', tone: ChipTone.accent)
                      else
                        const AppChip('Joined', tone: ChipTone.green),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (!isMember)
          GradientButton(
            label: plan.isFull ? 'This plan is full' : 'Join this plan',
            icon: LucideIcons.userPlus,
            loading: busy,
            onPressed: plan.isFull
                ? null
                : () async {
                    final r = await ref
                        .read(planActionsProvider.notifier)
                        .join(plan);
                    if (!context.mounted) return;
                    showAppSnack(
                      context,
                      r.error ?? "You're in! Welcome to ${plan.title}.",
                      error: !r.isOk,
                    );
                  },
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: GradientButton(
                  label: 'Invite',
                  icon: LucideIcons.userPlus,
                  onPressed: () => context.push(Routes.invite(plan.id)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GradientButton(
                  label: votingOpen ? 'Vote' : 'Results',
                  icon: LucideIcons.squareCheckBig,
                  onPressed: plan.candidateDates.isEmpty
                      ? null
                      : () => context.push(Routes.vote(plan.id)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (isHost)
            Row(
              children: [
                Expanded(
                  child: OutlineAppButton(
                    label: 'Edit',
                    icon: LucideIcons.pencil,
                    onPressed: () => context.push(Routes.editPlan(plan.id)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlineAppButton(
                    label: 'Delete',
                    icon: LucideIcons.trash2,
                    color: AppColors.danger,
                    onPressed: () =>
                        confirmAndDelete(context, ref, plan, popAfter: true),
                  ),
                ),
              ],
            )
          else
            OutlineAppButton(
              label: 'Leave plan',
              icon: LucideIcons.logOut,
              color: AppColors.danger,
              onPressed: () => confirmAndLeave(context, ref, plan),
            ),
        ],
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 12),
    child: Row(
      children: [
        Icon(icon, size: 17, color: AppColors.lavender),
        const SizedBox(width: 11),
        Expanded(child: Text(label, style: AppText.body)),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Text(
            value.isEmpty ? '—' : value,
            textAlign: TextAlign.right,
            style: AppText.title.copyWith(fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

class _VotingSummary extends StatelessWidget {
  const _VotingSummary({required this.plan, required this.now});
  final Plan plan;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    if (plan.candidateDates.isEmpty) {
      return const AppCard(
        child: Text('No dates to vote on for this plan.', style: AppText.body),
      );
    }
    final open = plan.isVotingOpen(now);
    final leading = plan.leadingDateIndex;
    final String headline;
    final String sub;
    if (plan.status == PlanStatus.confirmed || plan.votingClosed) {
      headline = 'Date confirmed';
      sub = Fmt.fullDate(plan.dateTime);
    } else if (open) {
      headline = leading == null
          ? 'No votes yet'
          : 'Leading: ${Fmt.fullDate(plan.candidateDates[leading])}';
      sub = plan.votingDeadline == null
          ? 'Voting is open'
          : 'Closes in ${Fmt.countdown(plan.votingDeadline!.difference(now))}';
    } else {
      headline = 'Voting ended';
      sub = leading == null
          ? 'Waiting for the host to pick a date'
          : 'Most votes: ${Fmt.fullDate(plan.candidateDates[leading])}';
    }
    return FeatureBanner(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const RoundIcon(
            icon: LucideIcons.squareCheckBig,
            color: AppColors.lavender,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(headline, style: AppText.title),
                Text(sub, style: AppText.body.copyWith(fontSize: 11)),
              ],
            ),
          ),
          Text(
            '${plan.votedCount}/${plan.memberCount}\nvoted',
            textAlign: TextAlign.right,
            style: AppText.small.copyWith(
              color: AppColors.indigoSoft,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
