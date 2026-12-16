import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';

/// Animated PlanMates brand mark: a violet glow, the sparkle logo fading and
/// scaling in, then the "planmates." wordmark and an optional tagline.
///
/// One [AnimationController] drives everything through staggered [Interval]s,
/// so the motion stays smooth (no timers). [onCompleted] fires once at the end.
class AnimatedLogo extends StatefulWidget {
  const AnimatedLogo({
    super.key,
    this.size = 92,
    this.showWordmark = true,
    this.tagline,
    this.duration = const Duration(milliseconds: 1600),
    this.onCompleted,
  });

  /// Size of the rounded logo tile.
  final double size;
  final bool showWordmark;
  final String? tagline;
  final Duration duration;
  final VoidCallback? onCompleted;

  @override
  State<AnimatedLogo> createState() => _AnimatedLogoState();
}

class _AnimatedLogoState extends State<AnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  late final Animation<double> _logoFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
  );
  late final Animation<double> _logoScale = Tween(begin: 0.72, end: 1.0)
      .animate(
        CurvedAnimation(
          parent: _c,
          curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
        ),
      );
  late final Animation<double> _glow = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.1, 0.6, curve: Curves.easeOut),
  );
  late final Animation<double> _wordFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.35, 0.7, curve: Curves.easeOut),
  );
  late final Animation<Offset> _wordSlide =
      Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _c,
          curve: const Interval(0.35, 0.75, curve: Curves.easeOutCubic),
        ),
      );
  late final Animation<double> _taglineFade = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.55, 0.95, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onCompleted?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: s * 2.4,
          height: s * 2.4,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Soft violet glow behind the logo.
              FadeTransition(
                opacity: _glow,
                child: Container(
                  width: s * 2.4,
                  height: s * 2.4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        AppColors.accent.withValues(alpha: 0.38),
                        AppColors.accent3.withValues(alpha: 0.12),
                        Colors.transparent,
                      ],
                      stops: const [0, 0.45, 1],
                    ),
                  ),
                ),
              ),
              FadeTransition(
                opacity: _logoFade,
                child: ScaleTransition(
                  scale: _logoScale,
                  child: _LogoTile(size: s),
                ),
              ),
            ],
          ),
        ),
        if (widget.showWordmark)
          FadeTransition(
            opacity: _wordFade,
            child: SlideTransition(
              position: _wordSlide,
              child: Text.rich(
                const TextSpan(
                  text: 'plan',
                  children: [
                    TextSpan(
                      text: 'mates.',
                      style: TextStyle(color: AppColors.accent),
                    ),
                  ],
                ),
                style: TextStyle(
                  fontFamily: AppText.font,
                  fontSize: s * 0.42,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
        if (widget.tagline != null) ...[
          const SizedBox(height: 8),
          FadeTransition(
            opacity: _taglineFade,
            child: Text(
              widget.tagline!,
              style: AppText.body.copyWith(fontSize: 13.5, letterSpacing: 0.2),
            ),
          ),
        ],
      ],
    );
  }
}

/// The rounded gradient tile with the sparkle icon (same as the native splash).
class _LogoTile extends StatelessWidget {
  const _LogoTile({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.accent, AppColors.accent3],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(size * 0.31),
      boxShadow: const [
        BoxShadow(
          color: Color(0x668B5CF6),
          blurRadius: 30,
          offset: Offset(0, 12),
        ),
      ],
    ),
    child: Icon(LucideIcons.sparkles, size: size * 0.52, color: Colors.white),
  );
}
