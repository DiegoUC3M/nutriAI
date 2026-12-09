import 'package:flutter/services.dart';
import 'package:sqflite_common/sqlite_api.dart';

import '../models/food.dart';
import '../models/recipe.dart';
import 'catalog_database.dart';
import 'sqlite_factory.dart';

final catalogRepository = CatalogRepository();

/// Typed, immutable snapshot of the SQL catalog. Planning reads this snapshot
/// without running hundreds of queries inside the portion optimizer.
class NutritionCatalog {
  final List<FoodItem> foods;
  final List<Recipe> recipes;
  late final Map<String, FoodItem> foodById = Map.unmodifiable({
    for (final food in foods) food.id: food,
  });
  late final Map<String, FoodItem> foodByName = Map.unmodifiable({
    for (final food in foods) food.name: food,
  });
  late final Map<String, Recipe> recipeById = Map.unmodifiable({
    for (final recipe in recipes) recipe.id: recipe,
  });

  NutritionCatalog(Iterable<FoodItem> foods, Iterable<Recipe> recipes)
    : foods = List.unmodifiable(foods),
      recipes = List.unmodifiable(recipes);
}

class CatalogRepository {
  Database? _database;
  NutritionCatalog? _catalog;
  Future<void>? _initializing;

  NutritionCatalog get catalog =>
      _catalog ??
      (throw StateError('Initialize the SQLite catalog before reading it'));

  Future<void> initialize({
    DatabaseFactory? factory,
    String? path,
    SqlAssetLoader? loadSql,
  }) {
    if (_catalog != null) return Future.value();
    return _initializing ??= _load(factory, path, loadSql);
  }

  Future<void> _load(
    DatabaseFactory? factory,
    String? path,
    SqlAssetLoader? loadSql,
  ) async {
    Database? opened;
    try {
      if (factory == null || path == null) {
        final location = await catalogDatabaseLocation();
        factory ??= location.factory;
        path ??= location.path;
      }
      opened = await openCatalogDatabase(
        factory: factory,
        path: path,
        loadSql: loadSql ?? rootBundle.loadString,
      );
      final loaded = await readCatalog(opened);
      _database = opened;
      _catalog = loaded;
    } catch (_) {
      await opened?.close();
      rethrow;
    } finally {
      _initializing = null;
    }
  }

  Future<void> close() async {
    await _initializing;
    await _database?.close();
    _database = null;
    _catalog = null;
  }
}

Future<NutritionCatalog> readCatalog(
  Database database,
) => database.transaction((txn) async {
  final allergens = <String, Set<String>>{};
  for (final row in await txn.query(
    'food_allergens',
    orderBy: 'food_id, allergen_name',
  )) {
    allergens
        .putIfAbsent(row['food_id'] as String, () => {})
        .add(row['allergen_name'] as String);
  }
  final foods = [
    for (final row in await txn.query('foods', orderBy: 'sort_order'))
      FoodItem(
        id: row['id'] as String,
        name: row['name'] as String,
        category: FoodCategory.values.byName(row['category'] as String),
        displayGroup: DisplayGroup.values.byName(
          row['display_group'] as String,
        ),
        proteinPer100g: (row['protein_per_100g'] as num).toDouble(),
        carbsPer100g: (row['carbs_per_100g'] as num).toDouble(),
        fatPer100g: (row['fat_per_100g'] as num).toDouble(),
        caloriesPer100g: (row['calories_per_100g'] as num).toInt(),
        allergenTags: Set.unmodifiable(allergens[row['id']] ?? {}),
        defaultServingG: (row['default_serving_g'] as num).toDouble(),
        defaultUnit: row['default_unit'] as String,
      ),
  ];
  final byId = {for (final food in foods) food.id: food};
  final ingredients = <String, List<RecipeIngredient>>{};
  for (final row in await txn.query(
    'recipe_ingredients',
    orderBy: 'recipe_id, position',
  )) {
    final food = byId[row['food_id']];
    if (food == null) throw StateError('Ingredient references an unknown food');
    ingredients
        .putIfAbsent(row['recipe_id'] as String, () => [])
        .add(RecipeIngredient(food, (row['grams'] as num).toDouble()));
  }
  final types = <String, Set<MealType>>{};
  for (final row in await txn.query(
    'recipe_meal_types',
    orderBy: 'recipe_id, meal_type',
  )) {
    types
        .putIfAbsent(row['recipe_id'] as String, () => {})
        .add(MealType.values.byName(row['meal_type'] as String));
  }
  final recipes = <Recipe>[];
  for (final row in await txn.query('recipes', orderBy: 'sort_order')) {
    final id = row['id'] as String;
    if ((ingredients[id]?.isEmpty ?? true) || (types[id]?.isEmpty ?? true)) {
      throw StateError('Recipe $id is missing ingredients or meal types');
    }
    final recipe = Recipe(
      id: id,
      name: row['name'] as String,
      nameEn: row['name_en'] as String,
      preparation: row['preparation'] as String,
      preparationEn: row['preparation_en'] as String,
      minServings: (row['min_servings'] as num).toDouble(),
      maxServings: (row['max_servings'] as num).toDouble(),
      ingredients: List.unmodifiable(ingredients[id]!),
      mealTypes: Set.unmodifiable(types[id]!),
    );
    if (recipe.calories <= 0) throw StateError('Recipe $id has no energy');
    recipes.add(recipe);
  }
  if (foods.isEmpty || recipes.isEmpty) {
    throw StateError('The SQLite catalog is empty');
  }
  return NutritionCatalog(foods, recipes);
});
