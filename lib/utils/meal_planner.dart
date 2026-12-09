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
    if (config.days < 1 || config.days > 30) {
      throw ArgumentError('Invalid meal plan targets or duration');
    }
    final plan = _PlanContext(config, recipes);
    final rng = random ?? Random();
    final history = _emptyHistory();
    final uses = <String, int>{};
    final days = <DietDay>[];
    for (var day = 0; day < config.days; day++) {
      final best = _bestDay(plan, history, uses, rng);
      for (var i = 0; i < plan.slots.length; i++) {
        _remember(best[i].recipe.id, plan.slots[i].type, history, uses);
      }
      days.add(_toDay(day + 1, plan.slots, best));
    }
    return days;
  }

  /// A new version of one day. Recipes eaten on [recentDays] count for
  /// variety, and up to five attempts try to differ from [previousDay].
  static DietDay generateDay(
    MealPlanConfig config, {
    required int dayNumber,
    DietDay? previousDay,
    List<DietDay> recentDays = const [],
    Random? random,
    List<Recipe>? recipes,
  }) {
    final plan = _PlanContext(config, recipes);
    final rng = random ?? Random();
    final previousSignature =
        previousDay == null ? null : _daySignature(previousDay);
    late DietDay candidate;
    for (var attempt = 0; attempt < 5; attempt++) {
      final history = _emptyHistory();
      final uses = <String, int>{};
      _seedHistory(plan.slots, recentDays, history, uses);
      candidate = _toDay(
        dayNumber,
        plan.slots,
        _bestDay(plan, history, uses, rng),
      );
      if (_daySignature(candidate) != previousSignature) return candidate;
    }
    return candidate;
  }

  /// Replaces only `day.meals[mealIndex]` with a different compatible recipe,
  /// keeping the rest of the day, and sizes it so that the day totals land
  /// as close to the targets as possible. Returns null when the slot has no
  /// other compatible recipe or the day does not match the config's slots.
  static DietDay? regenerateMeal(
    MealPlanConfig config, {
    required DietDay day,
    required int mealIndex,
    List<DietDay> recentDays = const [],
    Random? random,
    List<Recipe>? recipes,
  }) {
    if (mealIndex < 0 || mealIndex >= day.meals.length) return null;
    final slots = _slotConfigs[config.mealsPerDay];
    final current = day.meals[mealIndex];
    if (slots == null ||
        slots.length != day.meals.length ||
        slots[mealIndex].name != current.name) {
      return null;
    }
    _validateTargets(config);
    final slot = slots[mealIndex];
    final currentIds = current.items.map((i) => i.recipeId).toSet();
    final pool = compatibleRecipes(config, recipes: recipes)
        .where((r) => r.mealTypes.contains(slot.type))
        .where((r) => !currentIds.contains(r.id))
        .toList();
    if (pool.isEmpty) return null;

    final rng = random ?? Random();
    final otherMeals = [
      for (var i = 0; i < day.meals.length; i++)
        if (i != mealIndex) day.meals[i],
    ];
    final history = _emptyHistory();
    final uses = <String, int>{};
    _seedHistory(
      slots,
      [...recentDays, DietDay(dayNumber: day.dayNumber, meals: otherMeals)],
      history,
      uses,
    );
    final today = {
      for (final meal in otherMeals)
        for (final item in meal.items)
          if (item.recipeId != null) item.recipeId!,
    };
    final fixed = _Totals.ofMeals(otherMeals);

    _Portion? best;
    var bestError = double.infinity;
    for (var attempt = 0; attempt < 8; attempt++) {
      final recipe = _pick(
        pool,
        slot,
        config,
        history[slot.type]!,
        uses,
        today,
        rng,
      );
      final portion = _Portion(recipe, _initialServings(recipe, slot, config));
      _fitServings([portion], config, fixed: fixed);
      final error = _nutritionError([portion], config, fixed: fixed);
      if (error < bestError) {
        best = portion;
        bestError = error;
      }
    }
    return DietDay(
      dayNumber: day.dayNumber,
      meals: List<Meal>.of(day.meals)
        ..[mealIndex] = Meal(
          name: current.name,
          items: [MealItem.fromRecipe(best!.recipe, best.servings)],
        ),
    );
  }

  static void _validateTargets(MealPlanConfig config) {
    if (!_slotConfigs.containsKey(config.mealsPerDay) ||
        [
          config.targetProtein,
          config.targetCarbs,
          config.targetFat,
        ].any((n) => !n.isFinite || n < 0) ||
        config.targetCalories <= 0) {
      throw ArgumentError('Invalid meal plan targets or duration');
    }
  }

  static Map<MealType, List<String>> _emptyHistory() => {
    for (final type in MealType.values) type: <String>[],
  };

  static void _remember(
    String recipeId,
    MealType type,
    Map<MealType, List<String>> history,
    Map<String, int> uses,
  ) {
    history[type]!.insert(0, recipeId);
    uses.update(recipeId, (n) => n + 1, ifAbsent: () => 1);
  }

  /// Count the recipes of existing days, oldest first, so that the last
  /// day in [days] is the most recent one. Legacy food-based meals have no
  /// recipe and are ignored.
  static void _seedHistory(
    List<_MealSlot> slots,
    List<DietDay> days,
    Map<MealType, List<String>> history,
    Map<String, int> uses,
  ) {
    final typeByName = {for (final s in slots) s.name: s.type};
    for (final day in days) {
      for (final meal in day.meals) {
        final type = typeByName[meal.name];
        if (type == null) continue;
        for (final item in meal.items) {
          final id = item.recipeId;
          if (id != null) _remember(id, type, history, uses);
        }
      }
    }
  }

  static String _daySignature(DietDay day) => day.meals
      .map(
        (m) => '${m.name}:${m.items.map((i) => i.recipeId ?? i.name).join('|')}',
      )
      .join('||');

  static double _initialServings(
    Recipe recipe,
    _MealSlot slot,
    MealPlanConfig config,
  ) => (config.targetCalories * slot.calorieFraction / recipe.calories).clamp(
    recipe.minServings,
    recipe.maxServings,
  );

  /// Explore different combinations of *complete dishes* for one day.
  /// Randomness affects recipe choice, never ingredient compatibility.
  static List<_Portion> _bestDay(
    _PlanContext plan,
    Map<MealType, List<String>> history,
    Map<String, int> uses,
    Random rng,
  ) {
    List<_Portion>? best;
    var bestError = double.infinity;
    for (var attempt = 0; attempt < 40; attempt++) {
      final portions = <_Portion>[];
      for (final slot in plan.slots) {
        final recipe = _pick(
          plan.byType[slot.type]!,
          slot,
          plan.config,
          history[slot.type]!,
          uses,
          portions.map((p) => p.recipe.id).toSet(),
          rng,
        );
        portions.add(
          _Portion(recipe, _initialServings(recipe, slot, plan.config)),
        );
      }
      _fitServings(portions, plan.config);
      final error = _nutritionError(portions, plan.config);
      if (error < bestError) {
        best = portions;
        bestError = error;
      }
    }
    return best!;
  }

  static DietDay _toDay(
    int dayNumber,
    List<_MealSlot> slots,
    List<_Portion> portions,
  ) => DietDay(
    dayNumber: dayNumber,
    meals: [
      for (var i = 0; i < slots.length; i++)
        Meal(
          name: slots[i].name,
          items: [MealItem.fromRecipe(portions[i].recipe, portions[i].servings)],
        ),
    ],
  );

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
  /// [fixed] holds meals of the day that are not being resized.
  static void _fitServings(
    List<_Portion> portions,
    MealPlanConfig config, {
    _Totals fixed = _Totals.zero,
  }) {
    for (final step in [0.1, 0.025]) {
      for (var pass = 0; pass < 4; pass++) {
        for (final portion in portions) {
          final original = portion.servings;
          var chosen = original;
          var best = _nutritionError(portions, config, fixed: fixed);
          for (final delta in [-step, step]) {
            portion.servings = (original + delta).clamp(
              portion.recipe.minServings,
              portion.recipe.maxServings,
            );
            final error = _nutritionError(portions, config, fixed: fixed);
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

  static double _nutritionError(
    List<_Portion> portions,
    MealPlanConfig c, {
    _Totals fixed = _Totals.zero,
  }) =>
      _relativeError(
        portions.fold(fixed.protein, (s, p) => s + p.recipe.protein * p.servings),
        c.targetProtein,
      ) +
      _relativeError(
        portions.fold(fixed.carbs, (s, p) => s + p.recipe.carbs * p.servings),
        c.targetCarbs,
      ) +
      _relativeError(
        portions.fold(fixed.fat, (s, p) => s + p.recipe.fat * p.servings),
        c.targetFat,
      ) +
      2 *
          _relativeError(
            portions.fold(
              fixed.calories,
              (s, p) => s + p.recipe.calories * p.servings,
            ),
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

/// Validated config plus the compatible recipes for each meal type.
class _PlanContext {
  final MealPlanConfig config;
  final List<_MealSlot> slots;
  final Map<MealType, List<Recipe>> byType;

  factory _PlanContext(MealPlanConfig config, List<Recipe>? recipes) {
    MealPlanner._validateTargets(config);
    final slots = _slotConfigs[config.mealsPerDay]!;
    final pool = MealPlanner.compatibleRecipes(config, recipes: recipes);
    final byType = {
      for (final type in MealType.values)
        type: pool.where((r) => r.mealTypes.contains(type)).toList(),
    };
    final missing = slots.where((s) => byType[s.type]!.isEmpty).toList();
    if (missing.isNotEmpty) {
      throw NoCompatibleRecipesException(missing.map((s) => s.name).toList());
    }
    return _PlanContext._(config, slots, byType);
  }

  const _PlanContext._(this.config, this.slots, this.byType);
}

/// Macro totals of meals that stay as they are.
class _Totals {
  final double protein;
  final double carbs;
  final double fat;
  final double calories;

  const _Totals(this.protein, this.carbs, this.fat, this.calories);

  static const zero = _Totals(0, 0, 0, 0);

  factory _Totals.ofMeals(List<Meal> meals) => _Totals(
    meals.fold(0, (s, m) => s + m.totalProtein),
    meals.fold(0, (s, m) => s + m.totalCarbs),
    meals.fold(0, (s, m) => s + m.totalFat),
    meals.fold(0, (s, m) => s + m.totalCalories),
  );
}

List<String> getMealSlotNames(int mealsPerDay) =>
    (_slotConfigs[mealsPerDay] ?? _slotConfigs[5]!).map((s) => s.name).toList();
