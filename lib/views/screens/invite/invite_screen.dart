import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/validators.dart';
import '../../../data/models/plan.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/plan_actions_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/invite_code_card.dart';
import '../../widgets/status_chip.dart';
import '../plan_details/plan_host_actions.dart';

class InviteScreen extends ConsumerWidget {
  const InviteScreen({super.key, required this.planId});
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
                ScreenHeader(title: 'Invite friends'),
                LoadingState(),
              ],
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const ScreenHeader(title: 'Invite friends'),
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
                      ScreenHeader(title: 'Invite friends'),
                      EmptyState(
                        icon: LucideIcons.calendarX,
                        title: 'Plan not found',
                        message: 'This plan may have been deleted.',
                      ),
                    ],
                  ),
                )
              : _InviteBody(plan: plan),
        ),
      ),
    );
  }
}

class _InviteBody extends ConsumerWidget {
  const _InviteBody({required this.plan});
  final Plan plan;

  String get _link => 'planmates.app/join/${plan.inviteCode}';

  String _message(String from) =>
      '$from invited you to "${plan.title}" on PlanMates! '
      '${Fmt.fullDate(plan.dateTime)} at ${plan.location}. '
      'Join with code ${plan.inviteCode} or open https://$_link';

  Future<void> _whatsApp(BuildContext context, String text) async {
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showAppSnack(
        context,
        'Could not open WhatsApp on this device.',
        error: true,
      );
    }
  }

  Future<void> _email(BuildContext context, WidgetRef ref, String text) async {
    final email = await _askEmail(context);
    if (email == null || !context.mounted) return;
    final uri = Uri(
      scheme: 'mailto',
      path: email,
      query:
          'subject=${Uri.encodeComponent('Join my plan: ${plan.title}')}'
          '&body=${Uri.encodeComponent(text)}',
    );
    final opened = await launchUrl(uri);
    if (!context.mounted) return;
    // Track the invite so it shows as "Pending" until the friend joins.
    final r = await ref
        .read(planActionsProvider.notifier)
        .addPendingInvite(plan, email);
    if (!context.mounted) return;
    if (!r.isOk) {
      showAppSnack(context, r.error!, error: true);
    } else if (!opened) {
      showAppSnack(
        context,
        'No email app found, but $email was added as pending.',
      );
    } else {
      showAppSnack(context, 'Invite sent to $email');
    }
  }

  Future<String?> _askEmail(BuildContext context) {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    return showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Invite by email'),
        content: Form(
          key: formKey,
          child: AppTextField(
            label: "Friend's email",
            hint: 'friend@example.com',
            icon: LucideIcons.mail,
            controller: controller,
            validator: Validators.email,
            keyboardType: TextInputType.emailAddress,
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
                Navigator.pop(dialog, controller.text.trim().toLowerCase());
              }
            },
            child: const Text('Send invite'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isHost = plan.isHost(user?.uid);
    final text = _message(user?.name ?? 'A friend');
    final notSynced = plan.syncPending;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 40),
      children: [
        ScreenHeader(
          title: 'Invite friends',
          subtitle: 'Bring your people along',
          trailing: CircleIconButton(
            icon: LucideIcons.ellipsis,
            tooltip: 'More',
            onPressed: () => showPlanMenu(context, ref, plan),
          ),
        ),
        FeatureBanner(
          padding: const EdgeInsets.fromLTRB(15, 20, 15, 15),
          child: Column(
            children: [
              const Icon(
                LucideIcons.userPlus,
                size: 32,
                color: AppColors.lavender,
              ),
              const SizedBox(height: 10),
              const Text('THE MORE, THE BETTER', style: AppText.eyebrow),
              const SizedBox(height: 4),
              const Text.rich(
                TextSpan(
                  text: 'Good plans are\nbetter ',
                  children: [
                    TextSpan(
                      text: 'shared.',
                      style: TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: AppText.h2,
              ),
              const SizedBox(height: 8),
              const SizedBox(
                width: 230,
                child: Text(
                  'Send your invite link or code to your favourite people.',
                  textAlign: TextAlign.center,
                  style: AppText.body,
                ),
              ),
              const SizedBox(height: 15),
              InviteCodeCard(
                code: plan.inviteCode,
                note: notSynced
                    ? 'This code starts working once the plan syncs.'
                    : null,
              ),
            ],
          ),
        ),
        const SectionHeader(title: 'Share invite link'),
        Material(
          color: AppColors.field,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
            side: const BorderSide(color: AppColors.borderStrong),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: 'https://$_link'));
              if (context.mounted) showAppSnack(context, 'Invite link copied');
            },
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 13),
                  const Icon(
                    LucideIcons.link,
                    size: 16,
                    color: AppColors.label,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _link,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFFBBBBBB),
                      ),
                    ),
                  ),
                  const Text(
                    'COPY',
                    style: TextStyle(
                      color: AppColors.accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 13),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _ShareTile(
              icon: LucideIcons.messageCircle,
              label: 'WhatsApp',
              onTap: () => _whatsApp(context, text),
            ),
            const SizedBox(width: 9),
            _ShareTile(
              icon: LucideIcons.mail,
              label: 'Email',
              onTap: () => _email(context, ref, text),
            ),
            const SizedBox(width: 9),
            _ShareTile(
              icon: LucideIcons.share2,
              label: 'More',
              onTap: () => SharePlus.instance.share(
                ShareParams(text: text, subject: 'Join my plan: ${plan.title}'),
              ),
            ),
          ],
        ),
        SectionHeader(
          title: 'Your crew',
          action:
              '${plan.memberCount + plan.pendingInvites.length - 1} invited',
        ),
        AppCard(
          child: Column(
            children: [
              for (final (i, p) in plan.participants.indexed) ...[
                if (i > 0) const Divider(height: 18),
                _MemberRow(
                  name: p.uid == user?.uid ? '${p.name} (you)' : p.name,
                  subtitle: p.uid == plan.hostId
                      ? 'Plan creator'
                      : 'Joined ${p.joinedAt == null ? '' : Fmt.shortDate(p.joinedAt!)}',
                  avatar: Avatar(
                    name: p.name,
                    colorSeed: p.uid == plan.hostId ? null : i,
                  ),
                  chip: p.uid == plan.hostId
                      ? const AppChip('Host', tone: ChipTone.accent)
                      : const AppChip('Joined', tone: ChipTone.green),
                  onRemove: isHost && p.uid != plan.hostId
                      ? () => _removeMember(context, ref, p)
                      : null,
                ),
              ],
              for (final email in plan.pendingInvites) ...[
                const Divider(height: 18),
                _MemberRow(
                  name: email.split('@').first,
                  subtitle: email,
                  avatar: Avatar(name: email, colorSeed: 4),
                  chip: const AppChip('Pending', tone: ChipTone.yellow),
                  onRemove: isHost
                      ? () => _removePending(context, ref, email)
                      : null,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (plan.candidateDates.isNotEmpty)
          GradientButton(
            label: 'Continue to Group Voting',
            icon: LucideIcons.chevronRight,
            onPressed: () => context.pushReplacement(Routes.vote(plan.id)),
          ),
        if (!isHost) ...[
          const SizedBox(height: 10),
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

  Future<void> _removeMember(
    BuildContext context,
    WidgetRef ref,
    Participant p,
  ) async {
    final ok = await confirmDialog(
      context,
      title: 'Remove ${p.name}?',
      message:
          '${p.name} will be removed from "${plan.title}" and their votes cleared.',
      confirmLabel: 'Remove',
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final r = await ref
        .read(planActionsProvider.notifier)
        .removeMember(plan, p);
    if (context.mounted) {
      showAppSnack(
        context,
        r.error ?? '${p.name} was removed.',
        error: !r.isOk,
      );
    }
  }

  Future<void> _removePending(
    BuildContext context,
    WidgetRef ref,
    String email,
  ) async {
    final r = await ref
        .read(planActionsProvider.notifier)
        .removePendingInvite(plan, email);
    if (context.mounted) {
      showAppSnack(
        context,
        r.error ?? 'Invite to $email removed.',
        error: !r.isOk,
      );
    }
  }
}

class _ShareTile extends StatelessWidget {
  const _ShareTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Column(
        children: [
          Icon(icon, size: 22, color: AppColors.text),
          const SizedBox(height: 4),
          Text(label, style: AppText.body),
        ],
      ),
    ),
  );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.name,
    required this.subtitle,
    required this.avatar,
    required this.chip,
    this.onRemove,
  });

  final String name;
  final String subtitle;
  final Widget avatar;
  final Widget chip;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      avatar,
      const SizedBox(width: 11),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: AppText.title.copyWith(fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: AppText.body.copyWith(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      chip,
      if (onRemove != null)
        IconButton(
          tooltip: 'Remove',
          visualDensity: VisualDensity.compact,
          onPressed: onRemove,
          icon: const Icon(
            LucideIcons.userMinus,
            size: 17,
            color: AppColors.muted,
          ),
        ),
    ],
  );
}
