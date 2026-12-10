import 'plan_category.dart';

/// Bundled cover images (assets/images/covers/). Plans store only the key,
/// e.g. "movies_2"; the image itself ships inside the app so it works offline.
class PlanCovers {
  PlanCovers._();

  static const _perCategory = 3;
  static const _folder = 'assets/images/covers';

  /// Keys for a category, e.g. movies → [movies_1, movies_2, movies_3].
  static List<String> keysFor(PlanCategory category) =>
      List.generate(_perCategory, (i) => '${category.name}_${i + 1}');

  static String defaultKey(PlanCategory category) => keysFor(category).first;

  static final Set<String> _allKeys = {
    for (final c in PlanCategory.values) ...keysFor(c),
  };

  /// True when [key] names one of the bundled covers.
  static bool isValid(Object? key) => key is String && _allKeys.contains(key);

  /// A safe key: [key] if it is a known cover, otherwise the category default.
  /// Old plans (no coverImage) and unknown values never crash.
  static String resolve(Object? key, PlanCategory category) =>
      isValid(key) ? key as String : defaultKey(category);

  static String assetPath(String key) => '$_folder/$key.webp';
}
