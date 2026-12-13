import 'dart:convert';

import 'food.dart';
import 'recipe.dart';

/// Snapshot of an ingredient: saved plans retain their quantities and macros
/// even if the bundled catalog changes in a later app version.
class MealIngredient {
  final String foodId;
  final String name;
  final FoodCategory category;
  final double grams;
  final double carbs;
  final double protein;
  final double fat;
  final int calories;

  const MealIngredient({
    required this.foodId,
    required this.name,
    required this.category,
    required this.grams,
    required this.carbs,
    required this.protein,
    required this.fat,
    required this.calories,
  });

  factory MealIngredient.fromFood(FoodItem food, double grams) =>
      MealIngredient(
        foodId: food.id,
        name: food.name,
        category: food.category,
        grams: grams,
        carbs: food.carbsForGrams(grams),
        protein: food.proteinForGrams(grams),
        fat: food.fatForGrams(grams),
        calories: food.caloriesForGrams(grams),
      );

  Map<String, dynamic> toJson() => {
    'foodId': foodId,
    'name': name,
    'category': category.name,
    'grams': grams,
    'carbs': carbs,
    'protein': protein,
    'fat': fat,
    'calories': calories,
  };

  factory MealIngredient.fromJson(Map<String, dynamic> j) => MealIngredient(
    foodId: j['foodId'] as String,
    name: j['name'] as String,
    category: FoodCategory.values.byName(j['category'] as String),
    grams: (j['grams'] as num).toDouble(),
    carbs: (j['carbs'] as num).toDouble(),
    protein: (j['protein'] as num).toDouble(),
    fat: (j['fat'] as num).toDouble(),
    calories: (j['calories'] as num).toInt(),
  );
}

class MealItem {
  final String name;
  final double carbs;
  final double protein;
  final double fat;
  final int calories;
  final double grams;
  final String? recipeId;

  /// Catalog id of a loose food (an item that is not a dish).
  final String? foodId;
  final String? nameEn;
  final String? preparation;
  final String? preparationEn;
  final double servings;
  final List<MealIngredient> ingredients;

  const MealItem(
    this.name,
    this.carbs,
    this.protein,
    this.fat,
    this.calories, {
    this.grams = 0,
    this.recipeId,
    this.foodId,
    this.nameEn,
    this.preparation,
    this.preparationEn,
    this.servings = 1,
    this.ingredients = const [],
  });

  factory MealItem.fromRecipe(Recipe recipe, double servings) {
    final ingredients = recipe.ingredients
        .map((i) => MealIngredient.fromFood(i.food, i.grams * servings))
        .toList();
    return MealItem(
      recipe.name,
      ingredients.fold(0, (sum, i) => sum + i.carbs),
      ingredients.fold(0, (sum, i) => sum + i.protein),
      ingredients.fold(0, (sum, i) => sum + i.fat),
      ingredients.fold(0, (sum, i) => sum + i.calories),
      grams: ingredients.fold(0, (sum, i) => sum + i.grams),
      recipeId: recipe.id,
      nameEn: recipe.nameEn,
      preparation: recipe.preparation,
      preparationEn: recipe.preparationEn,
      servings: servings,
      ingredients: List.unmodifiable(ingredients),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'carbs': carbs,
    'protein': protein,
    'fat': fat,
    'calories': calories,
    'grams': grams,
    if (recipeId != null) 'recipeId': recipeId,
    if (foodId != null) 'foodId': foodId,
    if (nameEn != null) 'nameEn': nameEn,
    if (preparation != null) 'preparation': preparation,
    if (preparationEn != null) 'preparationEn': preparationEn,
    'servings': servings,
    'ingredients': ingredients.map((i) => i.toJson()).toList(),
  };

  // Missing recipe fields identify legacy plans; do not fabricate ingredients.
  factory MealItem.fromJson(Map<String, dynamic> j) => MealItem(
    j['name'] as String,
    (j['carbs'] as num).toDouble(),
    (j['protein'] as num).toDouble(),
    (j['fat'] as num).toDouble(),
    (j['calories'] as num).toInt(),
    grams: (j['grams'] as num?)?.toDouble() ?? 0,
    recipeId: j['recipeId'] as String?,
    foodId: j['foodId'] as String?,
    nameEn: j['nameEn'] as String?,
    preparation: j['preparation'] as String?,
    preparationEn: j['preparationEn'] as String?,
    servings: (j['servings'] as num?)?.toDouble() ?? 1,
    ingredients: List.unmodifiable(
      (j['ingredients'] as List? ?? []).map(
        (i) => MealIngredient.fromJson(i as Map<String, dynamic>),
      ),
    ),
  );
}

class Meal {
  final String name;
  final List<MealItem> items;

  const Meal({required this.name, required this.items});

  int get totalCalories => items.fold(0, (sum, item) => sum + item.calories);
  double get totalProtein => items.fold(0.0, (sum, item) => sum + item.protein);
  double get totalCarbs => items.fold(0.0, (sum, item) => sum + item.carbs);
  double get totalFat => items.fold(0.0, (sum, item) => sum + item.fat);

  Map<String, dynamic> toJson() => {
    'name': name,
    'items': items.map((i) => i.toJson()).toList(),
  };

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
    name: j['name'] as String,
    items: (j['items'] as List)
        .map((i) => MealItem.fromJson(i as Map<String, dynamic>))
        .toList(),
  );
}

class DietDay {
  final int dayNumber;
  final List<Meal> meals;

  const DietDay({required this.dayNumber, required this.meals});

  int get totalCalories => meals.fold(0, (sum, m) => sum + m.totalCalories);
  double get totalProtein => meals.fold(0.0, (sum, m) => sum + m.totalProtein);
  double get totalCarbs => meals.fold(0.0, (sum, m) => sum + m.totalCarbs);
  double get totalFat => meals.fold(0.0, (sum, m) => sum + m.totalFat);

  Map<String, dynamic> toJson() => {
    'dayNumber': dayNumber,
    'meals': meals.map((m) => m.toJson()).toList(),
  };

  factory DietDay.fromJson(Map<String, dynamic> j) => DietDay(
    dayNumber: (j['dayNumber'] as num).toInt(),
    meals: (j['meals'] as List)
        .map((m) => Meal.fromJson(m as Map<String, dynamic>))
        .toList(),
  );
}

/// Stable hash of a meal plan used to bind persisted checklist progress
/// (shopping items and completed meals) to the current plan.
String dietPlanSignature(List<DietDay> days) {
  final json = jsonEncode(days.map((d) => d.toJson()).toList());
  var hash = 0x811c9dc5;
  for (final unit in utf8.encode(json)) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16);
}
