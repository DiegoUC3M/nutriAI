import 'food.dart';

enum MealType { breakfast, snack, main }

/// Join between a recipe and a food, with grams for one reference serving.
class RecipeIngredient {
  final FoodItem food;
  final double grams;

  const RecipeIngredient(this.food, this.grams);

  String get foodId => food.id;
}

class Recipe {
  final String id;
  final String name;
  final String nameEn;
  final Set<MealType> mealTypes;
  final List<RecipeIngredient> ingredients;
  final String preparation;
  final String preparationEn;
  final double minServings;
  final double maxServings;

  Recipe({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.mealTypes,
    required this.ingredients,
    required this.preparation,
    required this.preparationEn,
    this.minServings = 0.6,
    this.maxServings = 1.8,
  });

  late final double protein = ingredients.fold(
    0,
    (sum, i) => sum + i.food.proteinForGrams(i.grams),
  );
  late final double carbs = ingredients.fold(
    0,
    (sum, i) => sum + i.food.carbsForGrams(i.grams),
  );
  late final double fat = ingredients.fold(
    0,
    (sum, i) => sum + i.food.fatForGrams(i.grams),
  );
  late final double calories = ingredients.fold(
    0,
    (sum, i) => sum + i.food.caloriesPer100g * i.grams / 100,
  );
}
