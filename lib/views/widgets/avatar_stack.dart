import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../core/utils/formatters.dart';

/// Gradient circle with the user's first initial.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.name, this.size = 37, this.colorSeed});

  final String name;
  final double size;
  final int? colorSeed;

  static const _palette = [
    Color(0xFF7B3B63),
    Color(0xFF345D7B),
    Color(0xFF3B7B5C),
    Color(0xFF7B6A34),
    Color(0xFF5B3B7B),
  ];

  @override
  Widget build(BuildContext context) {
    final seed = colorSeed;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: seed == null ? AppColors.avatarGradient : null,
        color: seed == null ? null : _palette[seed % _palette.length],
      ),
      child: Text(
        Fmt.initials(name),
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: size * 0.33,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Overlapping row of small initials avatars (`.mini-avatars`).
/// Shows up to [max] avatars and a "+N" bubble for the rest.
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.initials,
    this.max = 4,
    this.size = 24,
    this.borderColor = AppColors.surface,
  });

  final List<String> initials;
  final int max;
  final double size;
  final Color borderColor;

  static const _colors = [
    Color(0xFF8B5CF6),
    Color(0xFF4F46E5),
    Color(0xFF0E7490),
    Color(0xFF7B3B63),
    Color(0xFF777777),
  ];

  @override
  Widget build(BuildContext context) {
    final shown = initials.take(max).toList();
    final extra = initials.length - shown.length;
    final count = shown.length + (extra > 0 ? 1 : 0);
    if (count == 0) return const SizedBox.shrink();
    final overlap = size * 0.25;
    return SizedBox(
      height: size,
      width: size + (count - 1) * (size - overlap),
      child: Stack(
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              left: i * (size - overlap),
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < shown.length
                      ? _colors[i % _colors.length]
                      : AppColors.surface2,
                  border: Border.all(color: borderColor, width: 2),
                ),
                child: Text(
                  i < shown.length ? shown[i] : '+$extra',
                  style: TextStyle(
                    fontSize: size * 0.33,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
