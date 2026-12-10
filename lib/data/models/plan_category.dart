import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Activity categories shown in the category selector and filter pills.
enum PlanCategory {
  movies('Movies', LucideIcons.clapperboard),
  food('Food', LucideIcons.utensils),
  sports('Sports', LucideIcons.trophy),
  travel('Travel', LucideIcons.send),
  outdoor('Outdoor', LucideIcons.leaf),
  other('Other', LucideIcons.sparkles);

  const PlanCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  static PlanCategory fromName(String? name) => PlanCategory.values.firstWhere(
    (c) => c.name == name,
    orElse: () => PlanCategory.other,
  );
}
