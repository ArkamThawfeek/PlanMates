import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/formatters.dart';

/// Small statistic tile: a big number (counts up when it changes) and a label.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.value,
    required this.label,
    this.highlight = false,
  });

  final int value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: value),
            duration: const Duration(milliseconds: 600),
            builder: (context, v, _) => Text(
              Fmt.twoDigits(v),
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: highlight ? AppColors.accent : AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9.5, color: Color(0xFF888888)),
          ),
        ],
      ),
    );
  }
}
