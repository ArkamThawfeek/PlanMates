import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/errors/app_exception.dart';
import 'gradient_button.dart';

/// Friendly placeholder for empty lists, with an optional action button.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 20,
        vertical: compact ? 18 : 30,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceFlat,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Container(
            width: compact ? 44 : 56,
            height: compact ? 44 : 56,
            decoration: BoxDecoration(
              color: AppColors.selectedBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              icon,
              color: AppColors.lavender,
              size: compact ? 20 : 26,
            ),
          ),
          const SizedBox(height: 12),
          Text(title, style: AppText.h3, textAlign: TextAlign.center),
          const SizedBox(height: 5),
          Text(message, style: AppText.body, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: 210,
              child: GradientButton(
                label: actionLabel!,
                onPressed: onAction,
                height: 44,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Error placeholder with a Retry button.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: EmptyState(
        icon: LucideIcons.circleAlert,
        title: 'Something went wrong',
        message: friendlyError(error),
        actionLabel: 'Retry',
        onAction: onRetry,
      ),
    );
  }
}

/// Centered spinner used while data loads.
class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 40),
    child: Center(child: CircularProgressIndicator(strokeWidth: 2.6)),
  );
}
