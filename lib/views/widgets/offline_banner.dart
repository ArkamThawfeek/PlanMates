import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_theme.dart';

/// Slim banner shown at the top of every screen while the device is offline.
/// Slides in and out when connectivity changes.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: visible
          // Material gives the text a proper style (the banner sits above
          // every screen's Scaffold, so it has no Material ancestor).
          ? Material(
              type: MaterialType.transparency,
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.fromLTRB(16, top + 6, 16, 8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF42351C), Color(0xFF2A2140)],
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      LucideIcons.wifiOff,
                      size: 14,
                      color: Color(0xFFFFD879),
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        "You're offline · showing saved plans",
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppText.font,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFFD879),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const SizedBox(width: double.infinity),
    );
  }
}
