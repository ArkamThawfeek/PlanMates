import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/plan.dart';
import 'cover_image.dart';
import 'status_chip.dart';

/// Compact plan row: category icon, title, date · location and a status chip.
class PlanListTile extends StatelessWidget {
  const PlanListTile({
    super.key,
    required this.plan,
    this.onTap,
    this.trailing,
    this.subtitle,
  });

  final Plan plan;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            // Rounded cover thumbnail (bundled asset, works offline).
            SizedBox(
              width: 48,
              height: 48,
              child: CoverImage.plan(
                plan,
                borderRadius: BorderRadius.circular(12),
                iconSize: 20,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.title,
                    style: AppText.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle ??
                        '${Fmt.shortDate(plan.dateTime)} · ${plan.location}',
                    style: AppText.body.copyWith(fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? StatusChip(plan: plan),
          ],
        ),
      ),
    );
  }
}
