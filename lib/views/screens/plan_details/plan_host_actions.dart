import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../data/models/plan.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/plan_actions_viewmodel.dart';
import '../../widgets/common.dart';

/// Bottom sheet with the actions available for a plan.
/// Hosts: edit, cancel / reopen, mark completed, delete. Members: leave.
Future<void> showPlanMenu(BuildContext context, WidgetRef ref, Plan plan) {
  final isHost = plan.isHost(ref.read(currentUserProvider)?.uid);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) {
      Widget item(
        IconData icon,
        String label,
        VoidCallback onTap, {
        bool danger = false,
      }) => ListTile(
        leading: Icon(
          icon,
          size: 20,
          color: danger ? AppColors.danger : AppColors.lavender,
        ),
        title: Text(
          label,
          style: AppText.title.copyWith(
            fontSize: 14,
            color: danger ? AppColors.danger : AppColors.text,
          ),
        ),
        onTap: () {
          Navigator.pop(sheet);
          onTap();
        },
      );

      final active = plan.isActive;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            item(
              LucideIcons.eye,
              'View details',
              () => context.push(Routes.plan(plan.id)),
            ),
            item(
              LucideIcons.userPlus,
              'Invite friends',
              () => context.push(Routes.invite(plan.id)),
            ),
            if (isHost) ...[
              if (active)
                item(
                  LucideIcons.pencil,
                  'Edit plan',
                  () => context.push(Routes.editPlan(plan.id)),
                ),
              if (active)
                item(
                  LucideIcons.circleCheck,
                  'Mark as completed',
                  () => _complete(context, ref, plan),
                ),
              if (active)
                item(
                  LucideIcons.ban,
                  'Cancel plan',
                  () => _cancel(context, ref, plan),
                  danger: true,
                )
              else
                item(
                  LucideIcons.refreshCw,
                  'Reopen plan',
                  () => _reopen(context, ref, plan),
                ),
              item(
                LucideIcons.trash2,
                'Delete plan',
                () => confirmAndDelete(context, ref, plan),
                danger: true,
              ),
            ] else
              item(
                LucideIcons.logOut,
                'Leave plan',
                () => confirmAndLeave(context, ref, plan),
                danger: true,
              ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

void _snack(BuildContext context, ActionResult<Object?> r, String ok) {
  if (!context.mounted) return;
  final offline = r.value is Plan && (r.value as Plan).syncPending;
  showAppSnack(
    context,
    r.error ?? (offline ? '$ok Saved offline, will sync later.' : ok),
    error: !r.isOk,
  );
}

Future<void> _complete(BuildContext context, WidgetRef ref, Plan plan) async {
  final ok = await confirmDialog(
    context,
    title: 'Mark as completed?',
    message: 'Great times! "${plan.title}" will move to your completed plans.',
    confirmLabel: 'Mark completed',
  );
  if (!ok) return;
  final r = await ref.read(planActionsProvider.notifier).complete(plan);
  if (context.mounted) _snack(context, r, 'Plan marked as completed.');
}

Future<void> _cancel(BuildContext context, WidgetRef ref, Plan plan) async {
  final ok = await confirmDialog(
    context,
    title: 'Cancel this plan?',
    message:
        'Everyone in "${plan.title}" will see it as cancelled. You can reopen it later.',
    confirmLabel: 'Cancel plan',
    destructive: true,
  );
  if (!ok) return;
  final r = await ref.read(planActionsProvider.notifier).cancel(plan);
  if (context.mounted) _snack(context, r, 'Plan cancelled.');
}

Future<void> _reopen(BuildContext context, WidgetRef ref, Plan plan) async {
  final r = await ref.read(planActionsProvider.notifier).reopen(plan);
  if (context.mounted) _snack(context, r, 'Plan reopened.');
}

Future<void> confirmAndDelete(
  BuildContext context,
  WidgetRef ref,
  Plan plan, {
  bool popAfter = false,
}) async {
  final ok = await confirmDialog(
    context,
    title: 'Delete this plan?',
    message:
        '"${plan.title}" and all its votes will be removed for everyone. This cannot be undone.',
    confirmLabel: 'Delete',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  final router = GoRouter.of(context);
  final r = await ref.read(planActionsProvider.notifier).delete(plan);
  if (!context.mounted) return;
  _snack(context, r, 'Plan deleted.');
  if (r.isOk && popAfter && router.canPop()) router.pop();
}

Future<void> confirmAndLeave(
  BuildContext context,
  WidgetRef ref,
  Plan plan,
) async {
  final ok = await confirmDialog(
    context,
    title: 'Leave this plan?',
    message:
        'You will be removed from "${plan.title}" and your votes will be cleared.',
    confirmLabel: 'Leave',
    destructive: true,
  );
  if (!ok || !context.mounted) return;
  final router = GoRouter.of(context);
  final r = await ref.read(planActionsProvider.notifier).leave(plan);
  if (!context.mounted) return;
  _snack(context, r, 'You left the plan.');
  if (r.isOk && router.canPop()) router.pop();
}
