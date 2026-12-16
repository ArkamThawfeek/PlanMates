import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/plan.dart';
import 'cover_image.dart';
import 'status_chip.dart';

/// Large poster-style card for a plan (`.poster` in the design): dark
/// gradient, glowing circle, big category icon and the details at the bottom.
class PlanPosterCard extends StatelessWidget {
  const PlanPosterCard({
    super.key,
    required this.plan,
    this.onTap,
    this.height = 190,
    this.showDateChip = true,
    this.subtitle,
  });

  final Plan plan;
  final VoidCallback? onTap;
  final double height;
  final bool showDateChip;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final going = '${plan.memberCount} going';
    return ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Bundled cover photo (offline-safe), fills the card.
            CoverImage.plan(plan, iconSize: height > 160 ? 56 : 44),
            // Bottom fade so the chip, title and meta text stay readable.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  stops: [0, 0.55, 1],
                  colors: [
                    Color(0xE6000000),
                    Color(0x66000000),
                    Color(0x14000000),
                  ],
                ),
              ),
            ),
            // Small category badge in the corner.
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0x99080808),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: const Color(0x33FFFFFF)),
                ),
                child: Icon(
                  plan.category.icon,
                  size: 16,
                  color: AppColors.lavender,
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showDateChip)
                    Row(
                      children: [
                        AppChip(
                          Fmt.chipDate(plan.dateTime),
                          tone: ChipTone.accent,
                        ),
                        if (plan.syncPending) ...[
                          const SizedBox(width: 6),
                          StatusChip(plan: plan),
                        ],
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    plan.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.h2,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle ?? '${plan.location} · $going',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      fontSize: 10.5,
                      color: const Color(0xFFDDDDDD),
                    ),
                  ),
                ],
              ),
            ),
            // Ripple on top of the photo.
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
          ],
        ),
      ),
    );
  }
}
