import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

/// A selectable voting option with a radio dot, vote count, percentage and an
/// animated gradient progress bar underneath.
class VoteOptionCard extends StatelessWidget {
  const VoteOptionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.votes,
    required this.totalVotes,
    required this.selected,
    this.isWinner = false,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final int votes;
  final int totalVotes;
  final bool selected;
  final bool isWinner;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fraction = totalVotes == 0 ? 0.0 : votes / totalVotes;
    final percent = (fraction * 100).round();
    final highlight = selected || isWinner;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Material(
            color: highlight ? AppColors.selectedBg : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: highlight ? AppColors.accent : const Color(0xFF333333),
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _Radio(selected: selected),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: AppText.body.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          votes == 1 ? '1 vote' : '$votes votes',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: highlight
                                ? AppColors.indigoSoft
                                : AppColors.text,
                          ),
                        ),
                        Text(
                          '$percent%',
                          style: AppText.body.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 0),
          child: _AnimatedBar(fraction: fraction, highlight: highlight),
        ),
      ],
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 200),
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? AppColors.accent : const Color(0xFF777777),
        width: selected ? 5 : 1,
      ),
    ),
  );
}

class _AnimatedBar extends StatelessWidget {
  const _AnimatedBar({required this.fraction, required this.highlight});
  final double fraction;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 5,
        color: const Color(0xFF303030),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: fraction),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                gradient: highlight ? AppColors.progressGradient : null,
                color: highlight ? null : const Color(0xFF999999),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
