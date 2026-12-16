import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../data/models/plan.dart';
import '../../data/models/plan_category.dart';
import '../../data/models/plan_covers.dart';

/// A bundled plan cover image (works offline).
///
/// Shows a dark gradient placeholder until the image has decoded, and a
/// gradient with the category icon if the asset cannot be loaded.
class CoverImage extends StatelessWidget {
  const CoverImage({
    super.key,
    required this.coverKey,
    required this.category,
    this.borderRadius = BorderRadius.zero,
    this.iconSize = 28,
  });

  /// Convenience constructor for a plan.
  CoverImage.plan(
    Plan plan, {
    super.key,
    this.borderRadius = BorderRadius.zero,
    this.iconSize = 28,
  }) : coverKey = plan.coverImage,
       category = plan.category;

  final String coverKey;
  final PlanCategory category;
  final BorderRadius borderRadius;
  final double iconSize;

  static const _placeholderGradient = LinearGradient(
    colors: [Color(0xFF303030), Color(0xFF141414)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  Widget build(BuildContext context) {
    final path = PlanCovers.assetPath(PlanCovers.resolve(coverKey, category));
    return ClipRRect(
      borderRadius: borderRadius,
      child: Image.asset(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        gaplessPlayback: true,
        // Fade in once decoded; gradient placeholder until then.
        frameBuilder: (context, child, frame, wasSyncLoaded) {
          if (wasSyncLoaded) return child;
          return Stack(
            fit: StackFit.expand,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(gradient: _placeholderGradient),
              ),
              AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                child: child,
              ),
            ],
          );
        },
        errorBuilder: (context, error, stack) => DecoratedBox(
          decoration: const BoxDecoration(gradient: _placeholderGradient),
          child: Center(
            child: Icon(
              category.icon,
              size: iconSize,
              color: AppColors.lavender.withValues(alpha: 0.8),
            ),
          ),
        ),
      ),
    );
  }
}

/// Decodes the covers of [plans] ahead of time so cards appear instantly.
void precacheCovers(BuildContext context, Iterable<Plan> plans) {
  final seen = <String>{};
  for (final p in plans) {
    if (seen.add(p.coverAsset)) {
      precacheImage(AssetImage(p.coverAsset), context, onError: (_, _) {});
    }
  }
}
