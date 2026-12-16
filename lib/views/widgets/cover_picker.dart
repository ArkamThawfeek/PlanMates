import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../data/models/plan_category.dart';
import '../../data/models/plan_covers.dart';
import 'cover_image.dart';

/// Horizontal row of the cover images for [category]. The selected cover gets
/// a violet border and a check badge.
class CoverPicker extends StatefulWidget {
  const CoverPicker({
    super.key,
    required this.category,
    required this.selected,
    required this.onChanged,
  });

  final PlanCategory category;
  final String selected;
  final ValueChanged<String> onChanged;

  @override
  State<CoverPicker> createState() => _CoverPickerState();
}

class _CoverPickerState extends State<CoverPicker> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _precache();
  }

  @override
  void didUpdateWidget(CoverPicker old) {
    super.didUpdateWidget(old);
    if (old.category != widget.category) _precache();
  }

  void _precache() {
    for (final key in PlanCovers.keysFor(widget.category)) {
      precacheImage(
        AssetImage(PlanCovers.assetPath(key)),
        context,
        onError: (_, _) {},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final keys = PlanCovers.keysFor(widget.category);
    return SizedBox(
      height: 86,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: keys.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final key = keys[i];
          final selected = key == widget.selected;
          return Semantics(
            button: true,
            selected: selected,
            label: 'Cover ${i + 1}',
            child: GestureDetector(
              onTap: () => widget.onChanged(key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 130,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppColors.accent : AppColors.borderStrong,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: selected
                      ? const [
                          BoxShadow(color: Color(0x558B5CF6), blurRadius: 14),
                        ]
                      : null,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CoverImage(
                      coverKey: key,
                      category: widget.category,
                      borderRadius: BorderRadius.circular(12.5),
                      iconSize: 22,
                    ),
                    if (selected)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.buttonGradient,
                          ),
                          child: const Icon(
                            LucideIcons.check,
                            size: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
