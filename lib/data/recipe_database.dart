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
