import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/validators.dart';
import '../../../data/models/plan.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/plan_actions_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../../viewmodels/providers.dart';
import '../../../viewmodels/voting_viewmodel.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/vote_option_card.dart';
import '../plan_details/plan_host_actions.dart';

class VotingScreen extends ConsumerWidget {
  const VotingScreen({super.key, required this.planId});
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
                ScreenHeader(title: 'Group voting'),
                LoadingState(),
              ],
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const ScreenHeader(title: 'Group voting'),
                ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(planByIdProvider(planId)),
                ),
              ],
            ),
          ),
          data: (plan) => plan == null || plan.candidateDates.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    children: [
                      ScreenHeader(title: 'Group voting'),
                      EmptyState(
                        icon: LucideIcons.squareCheckBig,
                        title: 'Nothing to vote on',
                        message:
                            'This plan has no dates to vote on, or it was deleted.',
                      ),
                    ],
                  ),
                )
              : _VotingBody(plan: plan),
        ),
      ),
    );
  }
}

class _VotingBody extends ConsumerWidget {
  const _VotingBody({required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final now = ref.watch(nowProvider).value ?? DateTime.now();
    final selected = ref.watch(selectedDateProvider(plan.id));
    final busy = ref.watch(planActionsProvider);
    final isMember = plan.isMember(user?.uid);
    final isHost = plan.isHost(user?.uid);
    final open = plan.isVotingOpen(now);
    final myVote = plan.dateVotes[user?.uid];
    final confirmed = plan.status == PlanStatus.confirmed || plan.votingClosed;
    final totalVotes = plan.votedCount;

    final (String chip, ChipTone tone, String timing) = confirmed
        ? ('DATE CONFIRMED', ChipTone.green, Fmt.fullDate(plan.dateTime))
        : open
        ? (
            'VOTING OPEN',
            ChipTone.accent,
            plan.votingDeadline == null
                ? 'No deadline'
                : 'Closes in ${Fmt.countdown(plan.votingDeadline!.difference(now))}',
          )
        : ('VOTING ENDED', ChipTone.yellow, 'Waiting for the host');

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 40),
      children: [
        ScreenHeader(
          title: 'Group voting',
          subtitle: 'Decide together',
          trailing: isMember
              ? CircleIconButton(
                  icon: LucideIcons.ellipsis,
                  tooltip: 'More',
                  onPressed: () => showPlanMenu(context, ref, plan),
                )
              : null,
        ),
        FeatureBanner(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppChip(chip, tone: tone),
                  Text(timing, style: AppText.small),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      plan.title,
                      style: AppText.h2.copyWith(fontSize: 24),
                      maxLines: 2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(plan.category.icon, size: 20, color: AppColors.lavender),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                confirmed
                    ? 'The date is set. See you there!'
                    : 'Pick the date that works for your crew.',
                style: AppText.body.copyWith(color: const Color(0xFFC2A6C6)),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AvatarStack(
                    initials: plan.participants
                        .map((p) => Fmt.initials(p.name))
                        .toList(),
                    borderColor: const Color(0xFF1D1640),
                  ),
                  Text(
                    '${plan.votedCount} of ${plan.memberCount} voted',
                    style: AppText.small,
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(
          title: confirmed ? 'Final results' : 'Choose your date',
          action: open ? 'Select one' : null,
        ),
        for (var i = 0; i < plan.candidateDates.length; i++)
          VoteOptionCard(
            title: Fmt.fullDate(plan.candidateDates[i]),
            subtitle:
                '${Fmt.time(plan.candidateDates[i])}'
                '${myVote == i ? ' · Your vote' : ''}'
                '${i == 0 ? ' · Host pick' : ''}',
            votes: plan.votesFor(i),
            totalVotes: totalVotes,
            selected: confirmed
                ? plan.candidateDates[i] == plan.dateTime
                : selected == i,
            isWinner: confirmed && plan.candidateDates[i] == plan.dateTime,
            onTap: open && isMember
                ? () =>
                      ref.read(selectedDateProvider(plan.id).notifier).select(i)
                : null,
          ),
        SectionHeader(
          title: 'Activity suggestions',
          action: isMember && plan.isActive ? '＋ Add idea' : null,
          onAction: () => _addIdea(context, ref),
        ),
        if (plan.ideas.isEmpty)
          const AppCard(
            child: Text(
              'No ideas yet. Suggest something fun for the group!',
              style: AppText.body,
            ),
          )
        else
          AppCard(
            child: Column(
              children: [
                for (final (i, idea) in plan.sortedIdeas.indexed) ...[
                  if (i > 0) const Divider(height: 22),
                  _IdeaRow(
                    idea: idea,
                    voted: idea.voterIds.contains(user?.uid),
                    onToggle: isMember && plan.isActive
                        ? () async {
                            final r = await ref
                                .read(planActionsProvider.notifier)
                                .toggleIdea(plan, idea);
                            if (!r.isOk && context.mounted) {
                              showAppSnack(context, r.error!, error: true);
                            }
                          }
                        : null,
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 24),
        if (isMember && open)
          GradientButton(
            label: myVote == null ? 'Submit my vote' : 'Change my vote',
            icon: LucideIcons.check,
            loading: busy,
            onPressed: selected == null || selected == myVote
                ? null
                : () async {
                    final r = await ref
                        .read(planActionsProvider.notifier)
                        .voteForDate(plan, selected);
                    if (!context.mounted) return;
                    showAppSnack(
                      context,
                      r.error ??
                          'Vote saved for ${Fmt.fullDate(plan.candidateDates[selected])}',
                      error: !r.isOk,
                    );
                  },
          ),
        if (isMember && open && myVote != null && selected == myVote)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Center(
              child: Text(
                'Pick a different date to change your vote.',
                style: AppText.small,
              ),
            ),
          ),
        if (isHost && !confirmed && plan.isActive) ...[
          const SizedBox(height: 10),
          OutlineAppButton(
            label: 'Close voting & confirm date',
            icon: LucideIcons.calendarCheck,
            onPressed: () => _confirmDate(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _addIdea(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final title = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Suggest an activity'),
        content: Form(
          key: formKey,
          child: AppTextField(
            label: 'Your idea',
            hint: 'e.g. Beach & BBQ',
            icon: LucideIcons.lightbulb,
            controller: controller,
            validator: Validators.idea,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialog, controller.text.trim());
              }
            },
            child: const Text('Add idea'),
          ),
        ],
      ),
    );
    if (title == null || !context.mounted) return;
    final r = await ref.read(planActionsProvider.notifier).addIdea(plan, title);
    if (context.mounted) {
      showAppSnack(context, r.error ?? 'Idea added!', error: !r.isOk);
    }
  }

  Future<void> _confirmDate(BuildContext context, WidgetRef ref) async {
    var choice = plan.leadingDateIndex ?? 0;
    final picked = await showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Confirm the date'),
          content: RadioGroup<int>(
            groupValue: choice,
            onChanged: (v) => setState(() => choice = v ?? choice),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Voting will close and everyone will see the final date.',
                  style: AppText.body,
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < plan.candidateDates.length; i++)
                  RadioListTile<int>(
                    value: i,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.accent,
                    title: Text(
                      Fmt.fullDate(plan.candidateDates[i]),
                      style: AppText.title,
                    ),
                    subtitle: Text(
                      '${plan.votesFor(i)} ${plan.votesFor(i) == 1 ? 'vote' : 'votes'}',
                      style: AppText.small,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text(
                'Cancel',
                style: TextStyle(color: AppColors.muted),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, choice),
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final r = await ref
        .read(planActionsProvider.notifier)
        .confirmDate(plan, picked);
    if (context.mounted) {
      showAppSnack(
        context,
        r.error ??
            'Date confirmed: ${Fmt.fullDate(plan.candidateDates[picked])}',
        error: !r.isOk,
      );
    }
  }
}

class _IdeaRow extends StatelessWidget {
  const _IdeaRow({required this.idea, required this.voted, this.onToggle});
  final ActivityIdea idea;
  final bool voted;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final count = idea.voterIds.length;
    return Row(
      children: [
        const RoundIcon(icon: LucideIcons.lightbulb),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(idea.title, style: AppText.title.copyWith(fontSize: 12)),
              Text(
                'Suggested by ${idea.byName}',
                style: AppText.body.copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onToggle,
          child: AppChip(
            '$count ${count == 1 ? 'vote' : 'votes'}',
            tone: voted ? ChipTone.accent : ChipTone.neutral,
            icon: voted ? LucideIcons.check : LucideIcons.plus,
          ),
        ),
      ],
    );
  }
}
