import 'package:flutter/gestures.dart';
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
import 'terms_sheet.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  bool _showTermsError = false;

  // Makes the "Terms and Conditions" words tappable.
  final TapGestureRecognizer _termsTap = TapGestureRecognizer();

  @override
  void initState() {
    super.initState();
    _termsTap.onTap = _openTerms;
  }

  /// Opens the full Terms and Conditions. Tapping "I agree" ticks the box.
  Future<void> _openTerms() async {
    FocusScope.of(context).unfocus();
    final agreed = await showTermsSheet(context);
    if (agreed == true && mounted) {
      setState(() {
        _agreed = true;
        _showTermsError = false;
      });
    }
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState!.validate();
    setState(() => _showTermsError = !_agreed);
    if (!valid || !_agreed) return;

    final error = await ref
        .read(authViewModelProvider.notifier)
        .signUp(_name.text, _email.text, _password.text);
    if (!mounted) return;
    if (error != null) {
      showAppSnack(context, error, error: true);
    } else {
      TextInput.finishAutofillContext(); // offer to save only on success
      showAppSnack(context, 'Welcome to PlanMates, ${_name.text.trim()}!');
      // The router redirects to Home automatically once signed in.
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authViewModelProvider).isLoading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AuthMark(),
                  const SizedBox(height: 25),
                  const Text(
                    'MAKE TIME FOR YOUR PEOPLE',
                    style: AppText.eyebrow,
                  ),
                  const SizedBox(height: 8),
                  const AuthHeadline(
                    first: "Let's make\nplans ",
                    accent: 'happen.',
                  ),
                  const SizedBox(height: 9),
                  const SizedBox(
                    width: 275,
                    child: Text(
                      'Create your PlanMates account and turn your group chats into great memories.',
                      style: AppText.body,
                    ),
                  ),
                  AppTextField(
                    label: 'Full name',
                    hint: 'Your full name',
                    icon: LucideIcons.user,
                    controller: _name,
                    validator: Validators.name,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                  ),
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
                    hint: 'Create a password',
                    icon: LucideIcons.lock,
                    controller: _password,
                    validator: Validators.newPassword,
                    obscure: true,
                    autofillHints: const [AutofillHints.newPassword],
                  ),
                  AppTextField(
                    label: 'Confirm password',
                    hint: 'Confirm your password',
                    icon: LucideIcons.lockKeyhole,
                    controller: _confirm,
                    validator: Validators.confirmPassword(() => _password.text),
                    obscure: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 8),
                  AuthCheckbox(
                    value: _agreed,
                    onChanged: (v) => setState(() {
                      _agreed = v;
                      if (v) _showTermsError = false;
                    }),
                    child: Text.rich(
                      TextSpan(
                        text: 'I agree to the ',
                        children: [
                          // Clickable link that opens the full terms.
                          TextSpan(
                            text: 'Terms and Conditions',
                            recognizer: _termsTap,
                            style: const TextStyle(
                              color: AppColors.lavender,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                              decorationColor: AppColors.lavender,
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                  if (_showTermsError)
                    const Padding(
                      padding: EdgeInsets.only(left: 4, bottom: 4),
                      child: Text(
                        'Please accept the Terms and Conditions to create your account.',
                        style: TextStyle(
                          color: AppColors.danger,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  GradientButton(
                    label: 'Create Account',
                    icon: LucideIcons.chevronRight,
                    loading: loading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 28),
                  AuthFooter(
                    text: 'Already have an account? ',
                    action: 'Sign in',
                    onTap: () => context.go(Routes.signIn),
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
