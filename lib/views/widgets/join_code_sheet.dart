import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/router/app_router.dart';
import '../../app/theme/app_theme.dart';
import '../../core/validators.dart';
import '../../viewmodels/plan_actions_viewmodel.dart';
import 'app_text_field.dart';
import 'common.dart';
import 'gradient_button.dart';

/// Opens the "Join with code" bottom sheet. On success the user is taken to
/// the plan they joined.
Future<void> showJoinWithCodeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (_) => const _JoinSheet(),
  );
}

class _JoinSheet extends ConsumerStatefulWidget {
  const _JoinSheet();

  @override
  ConsumerState<_JoinSheet> createState() => _JoinSheetState();
}

class _JoinSheetState extends ConsumerState<_JoinSheet> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final result = await ref
        .read(planActionsProvider.notifier)
        .joinByCode(_code.text.trim().toUpperCase());
    if (!mounted) return;
    if (!result.isOk) {
      setState(() => _error = result.error);
      return;
    }
    final plan = result.value!;
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text("You joined ${plan.title}!")),
    );
    router.push(Routes.plan(plan.id));
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(planActionsProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('JOIN A PLAN', style: AppText.eyebrow),
            const SizedBox(height: 6),
            const Text('Got an invite code?', style: AppText.h2),
            const SizedBox(height: 4),
            const Text(
              'Enter the 6-character code a friend shared with you.',
              style: AppText.body,
            ),
            AppTextField(
              label: 'Invite code',
              hint: 'e.g. PM8K2X',
              icon: LucideIcons.ticket,
              controller: _code,
              validator: Validators.inviteCode,
              maxLength: 6,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                TextInputFormatter.withFunction(
                  (o, n) => n.copyWith(text: n.text.toUpperCase()),
                ),
              ],
              onSubmitted: (_) => _join(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    LucideIcons.circleAlert,
                    size: 15,
                    color: Color(0xFFF87171),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        color: Color(0xFFF87171),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            GradientButton(
              label: 'Join plan',
              icon: LucideIcons.userPlus,
              loading: busy,
              onPressed: _join,
            ),
          ],
        ),
      ),
    );
  }
}

/// Small helper so screens can show a snack after async work safely.
void snackIfMounted(BuildContext context, String? error, String success) {
  if (!context.mounted) return;
  showAppSnack(context, error ?? success, error: error != null);
}
