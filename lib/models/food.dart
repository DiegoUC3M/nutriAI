enum FoodCategory { protein, carb, fat, vegetable, fruit, dairy }

enum DisplayGroup {
  carne,
  pescado,
  marisco,
  legumbre,
  cerealTuberculo,
  verdura,
  fruta,
  lacteo,
  frutoSeco,
  semilla,
}

class FoodItem {
  /// Stable key used by recipe ingredients; independent of the display name.
  final String id;
  final String name;
  final FoodCategory category;
  final DisplayGroup displayGroup;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final int caloriesPer100g;
  final Set<String> allergenTags;
  final double defaultServingG;
  final String defaultUnit; // 'g', 'ml', 'ud'

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.displayGroup,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    required this.caloriesPer100g,
    this.allergenTags = const {},
    this.defaultServingG = 100,
    this.defaultUnit = 'g',
  });

  double proteinForGrams(double g) => proteinPer100g * g / 100;
  double carbsForGrams(double g) => carbsPer100g * g / 100;
  double fatForGrams(double g) => fatPer100g * g / 100;
  int caloriesForGrams(double g) => (caloriesPer100g * g / 100).round();
}
