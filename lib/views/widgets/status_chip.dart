import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../data/models/plan.dart';

enum ChipTone { neutral, accent, green, yellow, red }

/// Small rounded label (`.chip` in the design) in several colour tones.
class AppChip extends StatelessWidget {
  const AppChip(
    this.label, {
    super.key,
    this.tone = ChipTone.neutral,
    this.icon,
  });

  final String label;
  final ChipTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (Color? bg, Color fg) = switch (tone) {
      ChipTone.neutral => (AppColors.chipBg, const Color(0xFFDDDDDD)),
      ChipTone.accent => (null, Colors.white),
      ChipTone.green => (const Color(0xFF153B2C), const Color(0xFF82E4B7)),
      ChipTone.yellow => (const Color(0xFF42351C), const Color(0xFFFFD879)),
      ChipTone.red => (const Color(0xFF3F1D24), const Color(0xFFFDA4AF)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        gradient: tone == ChipTone.accent
            ? const LinearGradient(
                colors: [Color(0xFF7C3AED), AppColors.accent3],
              )
            : null,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 10, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: AppText.font,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip that shows a plan's status (or "Pending sync" for offline edits).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) {
    if (plan.syncPending) {
      return const AppChip('Pending sync', tone: ChipTone.yellow);
    }
    return switch (plan.status) {
      PlanStatus.voting => const AppChip('Voting', tone: ChipTone.yellow),
      PlanStatus.confirmed => const AppChip('Confirmed', tone: ChipTone.green),
      PlanStatus.completed => const AppChip('Completed'),
      PlanStatus.cancelled => const AppChip('Cancelled', tone: ChipTone.red),
    };
  }
}
