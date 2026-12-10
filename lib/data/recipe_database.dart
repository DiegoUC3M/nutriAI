import '../models/recipe.dart';
import 'catalog_repository.dart';
import 'food_database.dart';

/// These models are hydrated from SQLite, not a second source of catalog data.
List<Recipe> get recipeDatabase => catalogRepository.catalog.recipes;
Map<String, Recipe> get recipeById => catalogRepository.catalog.recipeById;

/// Offer preferences only for foods that the current recipe catalog uses.
Set<String> get recipeFoodNames => Set.unmodifiable(
  recipeDatabase.expand((r) => r.ingredients).map((i) => i.food.name),
);

/// Macro categories (proteins, carbs, fats) that the user's allergies and
/// dislikes leave without any recipe food. Plans only use recipe foods, so a
/// food outside every recipe does not count. The flow warns before it goes
/// on, as master did for the free-form catalog.
List<FoodCategory> emptyMacroCategories(
  Set<String> allergies,
  Set<String> exceptions,
  Set<String> disliked,
) {
  final names = recipeFoodNames;
  final pool = foodDatabase.where(
    (food) =>
        names.contains(food.name) &&
        !disliked.contains(food.name) &&
        (exceptions.contains(food.name) ||
            food.allergenTags.intersection(allergies).isEmpty),
  );
  return [
    for (final category in [
      FoodCategory.protein,
      FoodCategory.carb,
      FoodCategory.fat,
    ])
      if (!pool.any((food) => food.category == category)) category,
  ];
}

List<FoodGroup> recipeFoodGroups(
  Set<String> allergies,
  Set<String> exceptions,
) => filteredFoodGroups(allergies, exceptions)
    .map(
      (g) => FoodGroup(
        emoji: g.emoji,
        title: g.title,
        foods: g.foods.where(recipeFoodNames.contains).toList(),
      ),
    )
    .where((g) => g.foods.isNotEmpty)
    .toList();
