import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../../viewmodels/connectivity_viewmodel.dart';
import '../../../viewmodels/plans_viewmodel.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar_stack.dart';
import '../../widgets/common.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_chip.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final stats = ref.watch(planStatsProvider);
    final plans = ref.watch(myPlansProvider).value ?? const [];
    final pending = plans.where((p) => p.syncPending).length;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final busy = ref.watch(authViewModelProvider).isLoading;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 17, 20, kNavClearance),
        children: [
          const Text('YOUR ACCOUNT', style: AppText.eyebrow),
          const Text.rich(
            TextSpan(
              text: 'My ',
              children: [
                TextSpan(
                  text: 'profile.',
                  style: TextStyle(color: AppColors.accent),
                ),
              ],
            ),
            style: AppText.h1,
          ),
          const SizedBox(height: 20),
          FeatureBanner(
            child: Row(
              children: [
                Avatar(name: user?.name ?? '?', size: 64),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.name ?? '',
                        style: AppText.h2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user?.email ?? '',
                        style: AppText.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      AppChip(
                        online ? 'Online' : 'Offline',
                        tone: online ? ChipTone.green : ChipTone.yellow,
                        icon: online ? LucideIcons.wifi : LucideIcons.wifiOff,
                      ),
                    ],
                  ),
                ),
                CircleIconButton(
                  icon: LucideIcons.pencil,
                  tooltip: 'Edit name',
                  onPressed: () => _editName(context, ref, user?.name ?? ''),
                ),
              ],
            ),
          ),
          const SectionHeader(title: 'Your stats'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            padding: EdgeInsets.zero,
            children: [
              StatCard(value: stats.total, label: 'Total plans'),
              StatCard(
                value: stats.hosted,
                label: 'Plans hosted',
                highlight: true,
              ),
              StatCard(value: stats.completed, label: 'Completed'),
              StatCard(value: stats.friends, label: 'Friends'),
            ],
          ),
          const SectionHeader(title: 'Offline & sync'),
          AppCard(
            child: Row(
              children: [
                RoundIcon(
                  icon: pending == 0
                      ? LucideIcons.cloudCheck
                      : LucideIcons.cloudUpload,
                  color: pending == 0 ? AppColors.green : AppColors.yellow,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pending == 0
                            ? 'Everything is synced'
                            : '$pending waiting to sync',
                        style: AppText.title,
                      ),
                      Text(
                        pending == 0
                            ? 'Your plans are saved on this device for offline use.'
                            : 'They upload automatically when you are online.',
                        style: AppText.body.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (pending > 0 && online)
                  TextButton(
                    onPressed: () =>
                        ref.read(syncControllerProvider.notifier).syncNow(),
                    child: const Text('Sync now'),
                  ),
              ],
            ),
          ),
          const SectionHeader(title: 'About'),
          const AppCard(
            child: Row(
              children: [
                RoundIcon(
                  icon: LucideIcons.sparkles,
                  color: AppColors.lavender,
                ),
                SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('PlanMates 1.0', style: AppText.title),
                      Text('Make time for your people.', style: AppText.body),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          OutlineAppButton(
            label: busy ? 'Signing out...' : 'Sign out',
            icon: LucideIcons.logOut,
            color: AppColors.danger,
            onPressed: busy ? null : () => _signOut(context, ref, pending),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final controller = TextEditingController(text: current);
    final formKey = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit your name'),
        content: Form(
          key: formKey,
          child: AppTextField(
            label: 'Full name',
            hint: 'Your full name',
            icon: LucideIcons.user,
            controller: controller,
            validator: Validators.name,
            textCapitalization: TextCapitalization.words,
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
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name == current || !context.mounted) return;
    final error = await ref
        .read(authViewModelProvider.notifier)
        .updateName(name);
    if (context.mounted) {
      showAppSnack(context, error ?? 'Name updated.', error: error != null);
    }
  }

  Future<void> _signOut(
    BuildContext context,
    WidgetRef ref,
    int pending,
  ) async {
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: pending > 0
          ? 'You have $pending plan change(s) that have not synced yet. '
                'They will be lost if you sign out now.'
          : 'You can sign back in any time.',
      confirmLabel: 'Sign out',
      destructive: true,
    );
    if (ok) await ref.read(authViewModelProvider.notifier).signOut();
  }
}
