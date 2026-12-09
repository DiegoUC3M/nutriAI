import 'dart:math';

import '../data/recipe_database.dart';
import '../models/diet_plan.dart';
import '../models/recipe.dart';

class MealPlanConfig {
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;
  final int days;
  final int mealsPerDay;
  final String varietyLevel; // 'low', 'medium', 'high'
  final Set<String> favorites;
  final Set<String> allergies;
  final Set<String> allergyExceptions;
  final Set<String> disliked;

  const MealPlanConfig({
    required this.targetProtein,
    required this.targetCarbs,
    required this.targetFat,
    required this.days,
    required this.mealsPerDay,
    required this.varietyLevel,
    required this.favorites,
    required this.allergies,
    this.allergyExceptions = const {},
    required this.disliked,
  });

  int get targetCalories =>
      (targetProtein * 4 + targetCarbs * 4 + targetFat * 9).round();

  Map<String, dynamic> toJson() => {
    'targetProtein': targetProtein,
    'targetCarbs': targetCarbs,
    'targetFat': targetFat,
    'days': days,
    'mealsPerDay': mealsPerDay,
    'varietyLevel': varietyLevel,
    'favorites': favorites.toList(),
    'allergies': allergies.toList(),
    'allergyExceptions': allergyExceptions.toList(),
    'disliked': disliked.toList(),
  };

  factory MealPlanConfig.fromJson(Map<String, dynamic> j) => MealPlanConfig(
    targetProtein: (j['targetProtein'] as num).toDouble(),
    targetCarbs: (j['targetCarbs'] as num).toDouble(),
    targetFat: (j['targetFat'] as num).toDouble(),
    days: j['days'] as int,
    mealsPerDay: j['mealsPerDay'] as int,
    varietyLevel: j['varietyLevel'] as String,
    favorites: Set<String>.from(j['favorites'] as List),
    allergies: Set<String>.from(j['allergies'] as List),
    allergyExceptions: Set<String>.from(j['allergyExceptions'] as List? ?? []),
    disliked: Set<String>.from(j['disliked'] as List),
  );
}

class _MealSlot {
  final String name;
  final double calorieFraction;
  final MealType type;

  const _MealSlot(this.name, this.calorieFraction, this.type);
}

// ─── Configuración de slots según nº de comidas ──────────────────

const _slotConfigs = <int, List<_MealSlot>>{
  3: [
    _MealSlot('Desayuno', 0.30, MealType.breakfast),
    _MealSlot('Almuerzo', 0.40, MealType.main),
    _MealSlot('Cena', 0.30, MealType.main),
  ],
  4: [
    _MealSlot('Desayuno', 0.25, MealType.breakfast),
    _MealSlot('Almuerzo', 0.35, MealType.main),
    _MealSlot('Merienda', 0.10, MealType.snack),
    _MealSlot('Cena', 0.30, MealType.main),
  ],
  5: [
    _MealSlot('Desayuno', 0.25, MealType.breakfast),
    _MealSlot('Media mañana', 0.10, MealType.snack),
    _MealSlot('Almuerzo', 0.30, MealType.main),
    _MealSlot('Merienda', 0.10, MealType.snack),
    _MealSlot('Cena', 0.25, MealType.main),
  ],
  6: [
    _MealSlot('Desayuno', 0.20, MealType.breakfast),
    _MealSlot('Media mañana', 0.10, MealType.snack),
    _MealSlot('Almuerzo', 0.28, MealType.main),
    _MealSlot('Merienda', 0.10, MealType.snack),
    _MealSlot('Pre-cena', 0.07, MealType.snack),
    _MealSlot('Cena', 0.25, MealType.main),
  ],
};

class NoCompatibleRecipesException implements Exception {
  final List<String> mealSlots;
  const NoCompatibleRecipesException(this.mealSlots);
}

class MealPlanner {
  /// Filter entire recipes; removing a disliked/allergenic ingredient would
  /// silently change the dish. Exceptions apply only to the named food.
  static List<Recipe> compatibleRecipes(
    MealPlanConfig config, {
    List<Recipe>? recipes,
  }) => (recipes ?? recipeDatabase)
      .where(
        (recipe) => recipe.ingredients.every((ingredient) {
          final food = ingredient.food;
          return !config.disliked.contains(food.name) &&
              (config.allergyExceptions.contains(food.name) ||
                  food.allergenTags.intersection(config.allergies).isEmpty);
        }),
      )
      .toList();

  static List<String> missingMealSlots(MealPlanConfig config) {
    final recipes = compatibleRecipes(config);
    return (_slotConfigs[config.mealsPerDay] ?? [])
        .where((slot) => !recipes.any((r) => r.mealTypes.contains(slot.type)))
        .map((slot) => slot.name)
        .toList();
  }

  static List<DietDay> generate(
    MealPlanConfig config, {
    Random? random,
    List<Recipe>? recipes,
  }) {
    if (config.days < 1 ||
        config.days > 30 ||
        !_slotConfigs.containsKey(config.mealsPerDay) ||
        [
          config.targetProtein,
          config.targetCarbs,
          config.targetFat,
        ].any((n) => !n.isFinite || n < 0) ||
        config.targetCalories <= 0) {
      throw ArgumentError('Invalid meal plan targets or duration');
    }
    final rng = random ?? Random();
    final slots = _slotConfigs[config.mealsPerDay]!;
    final pool = compatibleRecipes(config, recipes: recipes);
    final byType = {
      for (final type in MealType.values)
        type: pool.where((r) => r.mealTypes.contains(type)).toList(),
    };
    final missing = slots.where((s) => byType[s.type]!.isEmpty).toList();
    if (missing.isNotEmpty) {
      throw NoCompatibleRecipesException(missing.map((s) => s.name).toList());
    }

    final history = <MealType, List<String>>{
      for (final type in MealType.values) type: [],
    };
    final uses = <String, int>{};
    final days = <DietDay>[];
    for (var day = 0; day < config.days; day++) {
      List<_Portion>? best;
      var bestError = double.infinity;
      // Explore different combinations of *complete dishes* for each day.
      // Randomness affects recipe choice, never ingredient compatibility.
      for (var attempt = 0; attempt < 40; attempt++) {
        final portions = <_Portion>[];
        for (final slot in slots) {
          final recipe = _pick(
            byType[slot.type]!,
            slot,
            config,
            history[slot.type]!,
            uses,
            portions.map((p) => p.recipe.id).toSet(),
            rng,
          );
          portions.add(
            _Portion(
              recipe,
              (config.targetCalories * slot.calorieFraction / recipe.calories)
                  .clamp(recipe.minServings, recipe.maxServings),
            ),
          );
        }
        _fitServings(portions, config);
        final error = _nutritionError(portions, config);
        if (error < bestError) {
          best = portions;
          bestError = error;
        }
      }
      final meals = <Meal>[];
      for (var i = 0; i < slots.length; i++) {
        final portion = best![i];
        meals.add(
          Meal(
            name: slots[i].name,
            items: [MealItem.fromRecipe(portion.recipe, portion.servings)],
          ),
        );
        history[slots[i].type]!.insert(0, portion.recipe.id);
        uses.update(portion.recipe.id, (n) => n + 1, ifAbsent: () => 1);
      }
      days.add(DietDay(dayNumber: day + 1, meals: meals));
    }
    return days;
  }

  static Recipe _pick(
    List<Recipe> pool,
    _MealSlot slot,
    MealPlanConfig config,
    List<String> recent,
    Map<String, int> uses,
    Set<String> today,
    Random rng,
  ) {
    var candidates = pool.where((r) => !today.contains(r.id)).toList();
    if (candidates.isEmpty) candidates = pool;
    if (config.varietyLevel == 'high') {
      final leastUsed = candidates.map((r) => uses[r.id] ?? 0).reduce(min);
      candidates = candidates
          .where((r) => (uses[r.id] ?? 0) == leastUsed)
          .toList();
    } else if (config.varietyLevel == 'low') {
      final rotation = pool
          .where((r) => recent.contains(r.id) || today.contains(r.id))
          .map((r) => r.id)
          .toSet();
      if (rotation.length >= 3) {
        final reused = candidates
            .where((r) => rotation.contains(r.id))
            .toList();
        if (reused.isNotEmpty) candidates = reused;
      }
    } else {
      final fresh = candidates
          .where((r) => !recent.take(2).contains(r.id))
          .toList();
      if (fresh.isNotEmpty) candidates = fresh;
    }

    final weights = candidates.map((r) {
      final servings =
          (config.targetCalories * slot.calorieFraction / r.calories).clamp(
            r.minServings,
            r.maxServings,
          );
      final error =
          _relativeError(
            r.protein * servings,
            config.targetProtein * slot.calorieFraction,
          ) +
          _relativeError(
            r.carbs * servings,
            config.targetCarbs * slot.calorieFraction,
          ) +
          _relativeError(
            r.fat * servings,
            config.targetFat * slot.calorieFraction,
          );
      final favorites = r.ingredients
          .where((i) => config.favorites.contains(i.food.name))
          .length;
      return max(0.001, exp(-error) * (1 + favorites * 0.8));
    }).toList();
    var choice = rng.nextDouble() * weights.reduce((a, b) => a + b);
    for (var i = 0; i < candidates.length; i++) {
      choice -= weights[i];
      if (choice <= 0) return candidates[i];
    }
    return candidates.last;
  }

  /// Small bounded changes to whole recipes preserve their proportions.
  static void _fitServings(List<_Portion> portions, MealPlanConfig config) {
    for (final step in [0.1, 0.025]) {
      for (var pass = 0; pass < 4; pass++) {
        for (final portion in portions) {
          final original = portion.servings;
          var chosen = original;
          var best = _nutritionError(portions, config);
          for (final delta in [-step, step]) {
            portion.servings = (original + delta).clamp(
              portion.recipe.minServings,
              portion.recipe.maxServings,
            );
            final error = _nutritionError(portions, config);
            if (error < best) {
              best = error;
              chosen = portion.servings;
            }
          }
          portion.servings = chosen;
        }
      }
    }
  }

  static double _nutritionError(List<_Portion> portions, MealPlanConfig c) =>
      _relativeError(
        portions.fold(0, (s, p) => s + p.recipe.protein * p.servings),
        c.targetProtein,
      ) +
      _relativeError(
        portions.fold(0, (s, p) => s + p.recipe.carbs * p.servings),
        c.targetCarbs,
      ) +
      _relativeError(
        portions.fold(0, (s, p) => s + p.recipe.fat * p.servings),
        c.targetFat,
      ) +
      2 *
          _relativeError(
            portions.fold(0, (s, p) => s + p.recipe.calories * p.servings),
            c.targetCalories.toDouble(),
          );

  static double _relativeError(double actual, double target) =>
      pow((actual - target) / max(target, 1), 2).toDouble();
}

class _Portion {
  final Recipe recipe;
  double servings;
  _Portion(this.recipe, this.servings);
}

List<String> getMealSlotNames(int mealsPerDay) =>
    (_slotConfigs[mealsPerDay] ?? _slotConfigs[5]!).map((s) => s.name).toList();
