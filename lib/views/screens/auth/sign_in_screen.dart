import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../app/router/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/validators.dart';
import '../../../viewmodels/auth_viewmodel.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/common.dart';
import '../../widgets/gradient_button.dart';
import 'auth_widgets.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _password = TextEditingController();
  late bool _remember;

  @override
  void initState() {
    super.initState();
    final vm = ref.read(authViewModelProvider.notifier);
    _email = TextEditingController(text: vm.lastEmail ?? '');
    _remember = vm.rememberMe;
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final error = await ref
        .read(authViewModelProvider.notifier)
        .signIn(_email.text, _password.text, _remember);
    if (!mounted) return;
    if (error != null) {
      showAppSnack(context, error, error: true);
    } else {
      TextInput.finishAutofillContext(); // offer to save only on success
    }
  }

  Future<void> _forgotPassword() async {
    final controller = TextEditingController(text: _email.text.trim());
    final formKey = GlobalKey<FormState>();
    final email = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Enter your email and we'll send you a link to reset your password.",
                style: AppText.body,
              ),
              AppTextField(
                label: 'Email address',
                hint: 'you@example.com',
                icon: LucideIcons.mail,
                controller: controller,
                validator: Validators.email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (email == null || !mounted) return;
    final error = await ref
        .read(authViewModelProvider.notifier)
        .resetPassword(email);
    if (!mounted) return;
    showAppSnack(
      context,
      error ?? 'Reset link sent to $email. Check your inbox (and spam).',
      error: error != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authViewModelProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 46, 20, 24),
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthMark(),
                  const SizedBox(height: 25),
                  const Text('YOUR CREW IS WAITING', style: AppText.eyebrow),
                  const SizedBox(height: 8),
                  const AuthHeadline(
                    first: 'Good to see\nyou ',
                    accent: 'again.',
                  ),
                  const SizedBox(height: 9),
                  const SizedBox(
                    width: 260,
                    child: Text(
                      'Sign in and pick up where the good times left off.',
                      style: AppText.body,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Email address',
                    hint: 'you@example.com',
                    icon: LucideIcons.mail,
                    controller: _email,
                    validator: Validators.email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                  ),
                  AppTextField(
                    label: 'Password',
                    hint: 'Your password',
                    icon: LucideIcons.lock,
                    controller: _password,
                    validator: Validators.signInPassword,
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      AuthCheckbox(
                        value: _remember,
                        onChanged: (v) => setState(() => _remember = v),
                        child: const Text('Remember me', style: AppText.small),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: loading ? null : _forgotPassword,
                        child: const Text(
                          'Forgot password?',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GradientButton(
                    label: 'Sign In',
                    icon: LucideIcons.chevronRight,
                    loading: loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 40),
                  AuthFooter(
                    text: 'New to PlanMates? ',
                    action: 'Create account',
                    onTap: () => context.go(Routes.signUp),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
