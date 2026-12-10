import 'dart:math';

import '../data/food_database.dart';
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

/// How a meal is put together from loose foods (master's food-by-food
/// planner) when no dish fits.
enum _LooseKind { breakfast, snack, mainMeal, lightDinner }

class _MealSlot {
  final String name;
  final double calorieFraction;
  final MealType type;
  final _LooseKind loose;

  const _MealSlot(this.name, this.calorieFraction, this.type, this.loose);
}

// ─── Configuración de slots según nº de comidas ──────────────────

const _slotConfigs = <int, List<_MealSlot>>{
  3: [
    _MealSlot('Desayuno', 0.30, MealType.breakfast, _LooseKind.breakfast),
    _MealSlot('Almuerzo', 0.40, MealType.main, _LooseKind.mainMeal),
    _MealSlot('Cena', 0.30, MealType.main, _LooseKind.lightDinner),
  ],
  4: [
    _MealSlot('Desayuno', 0.25, MealType.breakfast, _LooseKind.breakfast),
    _MealSlot('Almuerzo', 0.35, MealType.main, _LooseKind.mainMeal),
    _MealSlot('Merienda', 0.10, MealType.snack, _LooseKind.snack),
    _MealSlot('Cena', 0.30, MealType.main, _LooseKind.lightDinner),
  ],
  5: [
    _MealSlot('Desayuno', 0.25, MealType.breakfast, _LooseKind.breakfast),
    _MealSlot('Media mañana', 0.10, MealType.snack, _LooseKind.snack),
    _MealSlot('Almuerzo', 0.30, MealType.main, _LooseKind.mainMeal),
    _MealSlot('Merienda', 0.10, MealType.snack, _LooseKind.snack),
    _MealSlot('Cena', 0.25, MealType.main, _LooseKind.lightDinner),
  ],
  6: [
    _MealSlot('Desayuno', 0.20, MealType.breakfast, _LooseKind.breakfast),
    _MealSlot('Media mañana', 0.10, MealType.snack, _LooseKind.snack),
    _MealSlot('Almuerzo', 0.28, MealType.main, _LooseKind.mainMeal),
    _MealSlot('Merienda', 0.10, MealType.snack, _LooseKind.snack),
    _MealSlot('Pre-cena', 0.07, MealType.snack, _LooseKind.snack),
    _MealSlot('Cena', 0.25, MealType.main, _LooseKind.lightDinner),
  ],
};

// Métodos de cocción para dar variedad a los nombres
const _cookingMethods = [
  'a la plancha',
  'al horno',
  'a la parrilla',
  'salteado',
  'al vapor',
];

// Alimentos aptos para desayuno
const _breakfastCarbs = {
  'Avena',
  'Pan integral',
  'Tortillas',
  'Pan de centeno',
  'Tortitas de arroz',
};
const _breakfastProteins = {'Huevos', 'Pavo', 'Claras de huevo'};

// En el desayuno, el cereal no pasa de 2,5 raciones y la proteína no baja
// de media ración (ni de una unidad, como un huevo).
const _breakfastCarbMaxServings = 2.5;
const _breakfastProteinMinServings = 0.5;

/// Loose foods are weighed in 5 g steps, as in master.
const _foodStep = 5.0;

class NoCompatibleRecipesException implements Exception {
  final List<String> mealSlots;
  const NoCompatibleRecipesException(this.mealSlots);
}

/// Builds plans from whole recipes (1.0.7). When the dishes cannot reach the
/// daily targets, or a meal has no compatible dish, it adds loose foods in
/// grams and, if needed, makes meals out of loose foods only (master).
class MealPlanner {
  /// Filter entire recipes; removing a disliked/allergenic ingredient would
  /// silently change the dish. Exceptions apply only to the named food.
  static List<Recipe> compatibleRecipes(
    MealPlanConfig config, {
    List<Recipe>? recipes,
  }) => (recipes ?? recipeDatabase)
      .where(
        (recipe) => recipe.ingredients.every((i) => _allowed(i.food, config)),
      )
      .toList();

  /// Foods a meal may use on their own, with the same filters as recipes.
  static List<FoodItem> compatibleFoods(MealPlanConfig config) =>
      foodDatabase.where((food) => _allowed(food, config)).toList();

  static bool _allowed(FoodItem food, MealPlanConfig config) =>
      !config.disliked.contains(food.name) &&
      (config.allergyExceptions.contains(food.name) ||
          food.allergenTags.intersection(config.allergies).isEmpty);

  /// Meals without any compatible dish. The planner fills them with loose
  /// foods; the flow tells the user first.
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
    final history = _History();
    final days = <DietDay>[];
    for (var day = 0; day < config.days; day++) {
      final parts = _planDay(plan, history, rng);
      history.addDay(plan.slots, parts);
      days.add(_toDay(day + 1, plan.slots, parts));
    }
    return days;
  }

  /// A new version of one day. Recipes and foods eaten on [recentDays]
  /// count for variety, and up to five attempts try to differ from
  /// [previousDay].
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
    final previousSignature = previousDay == null
        ? null
        : _daySignature(previousDay);
    late DietDay candidate;
    for (var attempt = 0; attempt < 5; attempt++) {
      final history = _History()..seed(plan.slots, recentDays);
      candidate = _toDay(dayNumber, plan.slots, _planDay(plan, history, rng));
      if (_daySignature(candidate) != previousSignature) return candidate;
    }
    return candidate;
  }

  /// Replaces only `day.meals[mealIndex]`, keeping the rest of the day. A
  /// different compatible dish comes first; loose foods complete it or, when
  /// no dish gets the day near its targets, make the meal. Returns null when
  /// nothing different fits or the day does not match the config's slots.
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
    final plan = _PlanContext(config, recipes, strict: false);
    final slot = plan.slots[mealIndex];
    final rng = random ?? Random();
    final otherMeals = [
      for (var i = 0; i < day.meals.length; i++)
        if (i != mealIndex) day.meals[i],
    ];
    final history = _History()
      ..seed(slots, [
        ...recentDays,
        DietDay(dayNumber: day.dayNumber, meals: otherMeals),
      ]);
    final today = {
      for (final meal in otherMeals)
        for (final item in meal.items)
          if (item.recipeId != null) item.recipeId!,
    };
    final fixed = _Totals.ofMeals(otherMeals);
    final currentSignature = _mealSignature(current);

    List<_Part>? best;
    var bestError = double.infinity;
    var bestMeets = false;
    void consider(List<_Part> start) {
      _fit(start, plan.goal, fixed: fixed);
      final parts = _finish(
        _complete(start, plan, rng, meals: {mealIndex}, fixed: fixed),
        plan,
        fixed: fixed,
      );
      if (parts.isEmpty || _partsSignature(parts) == currentSignature) return;
      final error = _error(parts, plan.goal, fixed: fixed);
      final meets = _meets(parts, plan.config, fixed: fixed);
      if ((meets && !bestMeets) || (meets == bestMeets && error < bestError)) {
        best = parts;
        bestError = error;
        bestMeets = meets;
      }
    }

    // Whole dishes first, as in 1.0.7.
    final currentIds = current.items.map((i) => i.recipeId).toSet();
    final pool = plan.byType[slot.type]!
        .where((r) => !currentIds.contains(r.id))
        .toList();
    if (pool.isNotEmpty) {
      final recent = history.recipes[slot.type]!;
      for (var attempt = 0; attempt < 8; attempt++) {
        final recipe = _pick(
          pool,
          slot,
          config,
          recent,
          history.uses,
          today,
          rng,
        );
        consider([
          _Part.recipe(
            mealIndex,
            recipe,
            _initialServings(recipe, slot, config),
          ),
        ]);
      }
      if (bestError > _closeEnough) {
        for (final recipe in _candidates(
          pool,
          config,
          recent,
          history.uses,
          today,
        )) {
          consider([
            _Part.recipe(
              mealIndex,
              recipe,
              _initialServings(recipe, slot, config),
            ),
          ]);
        }
      }
    }
    // A meal of loose foods when no dish gets the day close enough.
    if (!bestMeets) {
      for (var attempt = 0; attempt < 6; attempt++) {
        final parts = _composeLoose(plan, mealIndex, history.recent(), rng);
        if (parts.isNotEmpty) consider(parts);
      }
    }
    final chosen = best;
    if (chosen == null) return null;
    return DietDay(
      dayNumber: day.dayNumber,
      meals: List<Meal>.of(day.meals)
        ..[mealIndex] = Meal(name: current.name, items: _items(chosen)),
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

  static String _daySignature(DietDay day) => day.meals
      .map(
        (m) =>
            '${m.name}:${m.items.map((i) => i.recipeId ?? i.name).join('|')}',
      )
      .join('||');

  static String _mealSignature(Meal meal) =>
      (meal.items
              .map((i) => i.recipeId ?? i.foodId ?? _baseFoodName(i.name))
              .toList()
            ..sort())
          .join('|');

  static String _partsSignature(List<_Part> parts) =>
      (parts.map((p) => p.recipe?.id ?? p.food!.id).toList()..sort()).join('|');

  /// Food name without the "(150g)" suffix and the cooking method.
  static String _baseFoodName(String itemName) {
    var name = itemName.replaceAll(RegExp(r'\s*\([^)]*\)'), '');
    for (final method in _cookingMethods) {
      name = name.replaceAll(
        RegExp('\\s+${RegExp.escape(method)}\$', caseSensitive: false),
        '',
      );
    }
    return name.trim();
  }

  static double _initialServings(
    Recipe recipe,
    _MealSlot slot,
    MealPlanConfig config,
  ) => (config.targetCalories * slot.calorieFraction / recipe.calories).clamp(
    recipe.minServings,
    recipe.maxServings,
  );

  // ─── One day ─────────────────────────────────────────────────

  /// Dishes first; a favorite food that no compatible dish uses may join as
  /// a loose food; then loose foods close what the dishes cannot reach.
  static List<_Part> _planDay(_PlanContext plan, _History history, Random rng) {
    var parts = _bestBase(plan, history, rng);
    if (plan.favoriteExtras.isNotEmpty) {
      parts = _withFavorite(parts, plan, history, rng);
    }
    return _closeGap(parts, plan, history, rng);
  }

  /// Explore different combinations of *complete dishes* for one day.
  /// Randomness affects recipe choice, never ingredient compatibility. A
  /// meal without any compatible dish is made of loose foods.
  static List<_Part> _bestBase(
    _PlanContext plan,
    _History history,
    Random rng,
  ) {
    List<_Part>? best;
    var bestError = double.infinity;
    for (var attempt = 0; attempt < 40; attempt++) {
      final parts = <_Part>[];
      final recent = history.recent();
      final today = <String>{};
      for (var i = 0; i < plan.slots.length; i++) {
        final slot = plan.slots[i];
        final pool = plan.byType[slot.type]!;
        if (pool.isEmpty) {
          parts.addAll(_composeLoose(plan, i, recent, rng));
          continue;
        }
        final recipe = _pick(
          pool,
          slot,
          plan.config,
          history.recipes[slot.type]!,
          history.uses,
          today,
          rng,
        );
        today.add(recipe.id);
        parts.add(
          _Part.recipe(i, recipe, _initialServings(recipe, slot, plan.config)),
        );
      }
      _fit(parts, plan.goal);
      final error = _error(parts, plan.goal);
      if (error < bestError) {
        best = parts;
        bestError = error;
      }
    }
    _improveDay(best!, plan, history, bestError);
    return best;
  }

  /// Adds the least used favorite that no compatible dish contains, in the
  /// meal where it fits best by master's rules.
  static List<_Part> _withFavorite(
    List<_Part> parts,
    _PlanContext plan,
    _History history,
    Random rng,
  ) {
    final options = plan.favoriteExtras;
    final fewest = options.map((f) => history.looseUses[f.id] ?? 0).reduce(min);
    final least = options
        .where((f) => (history.looseUses[f.id] ?? 0) == fewest)
        .toList();
    final food = least[rng.nextInt(least.length)];
    List<_Part>? best;
    var bestError = double.infinity;
    for (var i = 0; i < plan.slots.length; i++) {
      final meal = parts.where((p) => p.meal == i).toList();
      if (meal.any((p) => p.contains(food)) ||
          !_canSupplement(food, plan.slots[i].loose, plan.foods, meal)) {
        continue;
      }
      final trial = [
        for (final p in parts) p.copy(),
        // At least half a serving, so that the favorite is really there.
        _foodPart(
          i,
          food,
          food.defaultServingG,
          plan.slots[i].loose,
          rng: rng,
          atLeast: food.defaultServingG / 2,
        ),
      ];
      _fit(trial, plan.goal);
      final error = _error(trial, plan.goal);
      if (error < bestError) {
        best = trial;
        bestError = error;
      }
    }
    return best ?? parts;
  }

  /// Loose foods close the gap the dishes leave. If that is not enough, the
  /// dishes that keep the day off target become loose-food meals, one at a
  /// time, until the day meets its targets.
  static List<_Part> _closeGap(
    List<_Part> base,
    _PlanContext plan,
    _History history,
    Random rng,
  ) {
    var current = _complete(base, plan, rng);
    var best = _finish(current, plan);
    if (_meets(best, plan.config)) return best;
    var bestError = _error(best, plan.goal);
    while (true) {
      final dishMeals = {
        for (final p in current)
          if (p.recipe != null) p.meal,
      };
      if (dishMeals.isEmpty) break;
      List<_Part>? roundBest;
      var roundError = double.infinity;
      for (final meal in dishMeals) {
        final kept = [
          for (final p in current)
            if (p.meal != meal || p.recipe == null) p.copy(),
        ];
        final added = _composeLoose(
          plan,
          meal,
          history.recent(),
          rng,
        ).where((p) => !kept.any((k) => k.meal == meal && k.contains(p.food!)));
        final trial = [...kept, ...added];
        _fit(trial, plan.goal);
        final completed = _complete(trial, plan, rng);
        final error = _error(completed, plan.goal);
        if (error < roundError) {
          roundBest = completed;
          roundError = error;
        }
      }
      current = roundBest!;
      final finished = _finish(current, plan);
      if (_meets(finished, plan.config)) return finished;
      final error = _error(finished, plan.goal);
      if (error < bestError) {
        best = finished;
        bestError = error;
      }
    }
    // Last resort for targets far from any usual meal (say 80 % of the
    // calories from protein): the side foods of loose meals (cereal at
    // lunch, vegetables, oil, the fruit next to a cereal) may drop out.
    // Meals may also stray further from their share of the day.
    if (current.any((p) => p.side)) {
      final goal = plan.goal.relaxed(_shareWeight / 10);
      final relaxed = [for (final p in current) p.relaxed()];
      _fit(relaxed, goal);
      final finished = _finish(
        _complete(relaxed, plan, rng, goal: goal),
        plan,
        goal: goal,
      );
      if (_meets(finished, plan.config) ||
          _error(finished, plan.goal) < bestError) {
        best = finished;
      }
    }
    return best;
  }

  /// Adds loose foods one at a time where they lower the error most, as
  /// master did: at most two per meal, only foods that suit the meal.
  static List<_Part> _complete(
    List<_Part> parts,
    _PlanContext plan,
    Random rng, {
    Set<int>? meals,
    _Totals fixed = _Totals.zero,
    _Goal? goal,
  }) {
    goal ??= plan.goal;
    var current = [for (final p in parts) p.copy()];
    _fit(current, goal, fixed: fixed);
    var error = _error(current, goal, fixed: fixed);
    final added = <int, int>{};
    for (var round = 0; round < 8; round++) {
      if (_meetsContinuous(current, plan.config, fixed)) break;
      final totals = _Totals.ofParts(current, fixed).values;
      final mealKcal = _mealCalories(current, goal);
      final scored = <(double, _Part)>[];
      for (var meal = 0; meal < plan.slots.length; meal++) {
        if (meals != null && !meals.contains(meal)) continue;
        if ((added[meal] ?? 0) >= 2) continue;
        final kind = plan.slots[meal].loose;
        final inMeal = current.where((p) => p.meal == meal).toList();
        for (final food in plan.foods) {
          if (inMeal.any((p) => p.contains(food)) ||
              !_canSupplement(food, kind, plan.foods, inMeal)) {
            continue;
          }
          final part = _foodPart(meal, food, 0, kind, optional: true);
          scored.add((_quickGain(part, totals, mealKcal, goal), part));
        }
      }
      if (scored.isEmpty) break;
      scored.sort((a, b) => b.$1.compareTo(a.$1));
      List<_Part>? bestTrial;
      var bestTrialError = error;
      for (final (_, part) in scored.take(10)) {
        final trial = [for (final p in current) p.copy(), part.copy()];
        _fit(trial, goal, fixed: fixed);
        final trialError = _error(trial, goal, fixed: fixed);
        if (trialError < bestTrialError - 1e-9 && trial.last.amount > 0) {
          bestTrial = trial;
          bestTrialError = trialError;
        }
      }
      if (bestTrial == null) break;
      final meal = bestTrial.last.meal;
      bestTrial.last.method = _methodFor(
        bestTrial.last.food!,
        plan.slots[meal].loose,
        rng,
      );
      added[meal] = (added[meal] ?? 0) + 1;
      current = bestTrial;
      error = bestTrialError;
    }
    return current;
  }

  /// Error drop from adding [part] at its best amount, the rest unchanged.
  static double _quickGain(
    _Part part,
    List<double> totals,
    List<double> mealKcal,
    _Goal goal,
  ) {
    var slope = 0.0;
    var curvature = 0.0;
    for (var k = 0; k < 4; k++) {
      slope += goal.factors[k] * (totals[k] - goal.targets[k]) * part.unit[k];
      curvature += goal.factors[k] * part.unit[k] * part.unit[k];
    }
    final kcal = part.unit[3];
    slope +=
        goal.shareFactor *
        (mealKcal[part.meal] - goal.mealTargets[part.meal]) *
        kcal;
    curvature += goal.shareFactor * kcal * kcal;
    if (curvature <= 0) return 0;
    final amount = part.bound(-slope / curvature);
    return -(2 * amount * slope + amount * amount * curvature);
  }

  /// Rounds loose foods to 5 g steps, refits the dishes and nudges each
  /// food by one step while that lowers the error.
  static List<_Part> _finish(
    List<_Part> parts,
    _PlanContext plan, {
    _Totals fixed = _Totals.zero,
    _Goal? goal,
  }) {
    final g = goal ?? plan.goal;
    final out = [for (final p in parts) p.copy()];
    for (final p in out) {
      if (p.food != null) p.amount = p.roundedAmount(p.amount);
    }
    _fit(out, g, fixed: fixed, dishesOnly: true);
    for (var pass = 0; pass < 4; pass++) {
      var improved = false;
      for (final p in out) {
        if (p.food == null || p.amount == 0) continue;
        var bestAmount = p.amount;
        var bestError = _error(out, g, fixed: fixed);
        final original = p.amount;
        for (final next in [original - _foodStep, original + _foodStep]) {
          final candidate = p.roundedAmount(next);
          if (candidate == original) continue;
          p.amount = candidate;
          final error = _error(out, g, fixed: fixed);
          if (error < bestError - 1e-12) {
            bestError = error;
            bestAmount = candidate;
          }
        }
        p.amount = bestAmount;
        if (bestAmount != original) improved = true;
      }
      _fit(out, g, fixed: fixed, dishesOnly: true);
      if (!improved) break;
    }
    out.removeWhere((p) => p.amount <= 0);
    return out;
  }

  // ─── Loose-food meals (master) ───────────────────────────────

  /// A meal of loose foods by master's rules, sized to the slot's share of
  /// the day. Empty when the foods left cannot make that kind of meal.
  static List<_Part> _composeLoose(
    _PlanContext plan,
    int meal,
    _Recent recent,
    Random rng,
  ) {
    final slot = plan.slots[meal];
    final config = plan.config;
    List<FoodItem> of(FoodCategory c) => plan.byCategory[c] ?? const [];
    final proteins = of(FoodCategory.protein);
    final carbs = of(FoodCategory.carb);
    final fats = of(FoodCategory.fat);
    final veggies = of(FoodCategory.vegetable);
    final fruits = of(FoodCategory.fruit);
    final dairy = of(FoodCategory.dairy);
    FoodItem pick(List<FoodItem> pool, List<String> used) =>
        _pickFood(pool, config.favorites, used, config.varietyLevel, rng);
    FoodItem cookingFat() {
      final olive = fats.where((f) => f.name == 'Aceite de oliva').toList();
      return olive.isNotEmpty ? olive.first : fats[rng.nextInt(fats.length)];
    }

    final picks = <(FoodItem, double, bool)>[];
    void add(FoodItem food, {double servings = 1, bool side = false}) =>
        picks.add((food, food.defaultServingG * servings, side));

    switch (slot.loose) {
      case _LooseKind.breakfast:
        // Un solo cereal de desayuno. Si no queda ninguno apto (alergias o
        // descartes), no se pone arroz ni quinoa: los hidratos salen de la
        // fruta.
        final cereals = carbs
            .where((f) => _breakfastCarbs.contains(f.name))
            .toList();
        if (cereals.isNotEmpty) add(pick(cereals, recent.carbs));
        final breakfastProteins = proteins
            .where((f) => _breakfastProteins.contains(f.name))
            .toList();
        if (breakfastProteins.isNotEmpty) {
          add(pick(breakfastProteins, []));
        } else if (proteins.isNotEmpty) {
          add(pick(proteins, []));
        }
        // Fruta o lácteo (sin cereal, siempre fruta)
        if (dairy.isNotEmpty && rng.nextBool()) {
          add(pick(dairy, []), side: true);
          if (cereals.isEmpty && fruits.isNotEmpty) add(pick(fruits, []));
        } else if (fruits.isNotEmpty) {
          add(pick(fruits, []), side: cereals.isNotEmpty);
        }
      case _LooseKind.snack:
        // Un snack: fruta, grasa o lácteo. Each snack food stays within one
        // serving, so while the servings fall short of the snack's calorie
        // budget a food of another kind joins it (fruit and yogurt, then
        // nuts).
        final options = [
          if (fruits.isNotEmpty) fruits,
          if (fats.isNotEmpty) fats,
          if (dairy.isNotEmpty) dairy,
        ];
        final minKcal =
            config.targetCalories * slot.calorieFraction * _mealBudget.$1;
        var kcal = 0.0;
        while (options.isNotEmpty && kcal < minKcal) {
          final food = pick(options.removeAt(rng.nextInt(options.length)), []);
          add(food);
          kcal += food.caloriesForGrams(food.defaultServingG);
        }
      case _LooseKind.mainMeal:
        final protein = proteins.isNotEmpty;
        if (protein) add(pick(proteins, recent.proteins));
        if (carbs.isNotEmpty) add(pick(carbs, recent.carbs), side: protein);
        if (veggies.isNotEmpty) {
          add(pick(veggies, recent.veggies), side: protein);
        }
        // Aceite de oliva como grasa de cocción preferida
        if (fats.isNotEmpty) add(cookingFat(), side: protein);
      case _LooseKind.lightDinner:
        final protein = proteins.isNotEmpty;
        if (protein) add(pick(proteins, recent.proteins));
        if (veggies.isNotEmpty) {
          final first = pick(veggies, recent.veggies);
          add(first, side: protein);
          // Segunda verdura para cenas
          final others = veggies.where((f) => f != first).toList();
          if (others.isNotEmpty) add(pick(others, []), side: protein);
        }
        // Carb ligero (porción reducida)
        if (carbs.isNotEmpty) {
          add(pick(carbs, []), servings: 0.6, side: protein);
        }
        if (fats.isNotEmpty) add(cookingFat(), side: protein);
    }

    final target = config.targetCalories * slot.calorieFraction;
    final initial = picks.fold(0.0, (s, e) => s + e.$1.caloriesForGrams(e.$2));
    final scale = (target / max(initial, 1.0)).clamp(0.3, 3.0);
    return [
      for (final (food, grams, side) in picks)
        _foodPart(meal, food, grams * scale, slot.loose, rng: rng, side: side),
    ];
  }

  /// A loose food with master's portion limits: 5–60 g of a fat, 20–350 g of
  /// a protein, 20–250 g of anything else. In a breakfast the cereal stays
  /// within 2.5 servings and the protein is at least half a serving (and
  /// one piece). A snack food stays within one serving.
  static _Part _foodPart(
    int meal,
    FoodItem food,
    double grams,
    _LooseKind kind, {
    Random? rng,
    bool optional = false,
    bool side = false,
    double atLeast = 0,
  }) {
    var low = max(atLeast, food.category == FoodCategory.fat ? 5.0 : 20.0);
    var high = switch (food.category) {
      FoodCategory.fat => 60.0,
      FoodCategory.protein => 350.0,
      _ => 250.0,
    };
    if (kind == _LooseKind.snack) {
      high = min(high, food.defaultServingG);
    }
    if (kind == _LooseKind.breakfast) {
      if (food.category == FoodCategory.carb) {
        high = min(high, food.defaultServingG * _breakfastCarbMaxServings);
      } else if (food.category == FoodCategory.protein) {
        low = max(
          low,
          max(
            food.defaultServingG * _breakfastProteinMinServings,
            food.gramsPerUnit ?? 0,
          ),
        );
      }
    }
    low = (low / _foodStep).ceil() * _foodStep;
    high = max(_foodStep, (high / _foodStep).floor() * _foodStep);
    if (low > high) low = high;
    final part = _Part.food(
      meal,
      food,
      low: low,
      high: high,
      optional: optional,
      side: side,
      method: rng == null ? null : _methodFor(food, kind, rng),
    );
    part.amount = optional && grams == 0 ? 0 : part.bound(grams);
    return part;
  }

  /// Proteins and vegetables of lunch and dinner get a cooking method.
  static String? _methodFor(FoodItem food, _LooseKind kind, Random rng) {
    final cooked =
        (kind == _LooseKind.mainMeal || kind == _LooseKind.lightDinner) &&
        (food.category == FoodCategory.protein ||
            food.category == FoodCategory.vegetable);
    return cooked ? _cookingMethods[rng.nextInt(_cookingMethods.length)] : null;
  }

  static bool _canSupplement(
    FoodItem food,
    _LooseKind kind,
    List<FoodItem> pool,
    List<_Part> meal,
  ) {
    final category = food.category;
    switch (kind) {
      case _LooseKind.breakfast:
        return switch (category) {
          FoodCategory.protein =>
            _breakfastProteins.contains(food.name) ||
                !pool.any((f) => _breakfastProteins.contains(f.name)),
          // Nunca dos cereales en el desayuno, ni arroz o quinoa.
          FoodCategory.carb =>
            _breakfastCarbs.contains(food.name) &&
                !meal.any((p) => p.has(FoodCategory.carb)),
          FoodCategory.fruit || FoodCategory.dairy => true,
          _ => false,
        };
      case _LooseKind.snack:
        return category == FoodCategory.fruit ||
            category == FoodCategory.dairy ||
            category == FoodCategory.fat;
      case _LooseKind.mainMeal:
      case _LooseKind.lightDinner:
        return category == FoodCategory.protein ||
            category == FoodCategory.carb ||
            category == FoodCategory.vegetable ||
            category == FoodCategory.fat;
    }
  }

  // ─── Fitting ─────────────────────────────────────────────────

  /// Projected coordinate descent on the same weighted error as [_error],
  /// which is quadratic in each amount: dish servings keep the recipe's
  /// proportions, loose foods move in grams. [fixed] holds meals of the day
  /// that are not resized.
  static void _fit(
    List<_Part> parts,
    _Goal goal, {
    _Totals fixed = _Totals.zero,
    bool dishesOnly = false,
  }) {
    final totals = _Totals.ofParts(parts, fixed).values;
    final mealKcal = _mealCalories(parts, goal);
    // Master's calorie budget (65–135 % of the slot's share) holds for
    // meals made only of loose foods; dishes have their serving limits.
    final budgeted = goal.budgets
        ? {for (final p in parts) p.meal}.difference({
            for (final p in parts)
              if (p.recipe != null) p.meal,
          })
        : const <int>{};
    for (var sweep = 0; sweep < 80; sweep++) {
      var moved = 0.0;
      for (final part in parts) {
        if (dishesOnly && part.recipe == null) continue;
        var slope = 0.0;
        var curvature = 0.0;
        for (var k = 0; k < 4; k++) {
          slope +=
              goal.factors[k] * (totals[k] - goal.targets[k]) * part.unit[k];
          curvature += goal.factors[k] * part.unit[k] * part.unit[k];
        }
        // Keep each meal near its slot's share of the day (a snack stays a
        // snack), as a softer goal than the daily totals.
        final kcal = part.unit[3];
        slope +=
            goal.shareFactor *
            (mealKcal[part.meal] - goal.mealTargets[part.meal]) *
            kcal;
        curvature += goal.shareFactor * kcal * kcal;
        if (curvature <= 0) continue;
        final ideal = part.amount - slope / curvature;
        final next = budgeted.contains(part.meal) && kcal > 0
            ? part.boundInMeal(
                ideal,
                others: mealKcal[part.meal] - kcal * part.amount,
                minKcal: goal.mealTargets[part.meal] * _mealBudget.$1,
                maxKcal: goal.mealTargets[part.meal] * _mealBudget.$2,
              )
            : part.bound(ideal);
        final delta = next - part.amount;
        if (delta == 0) continue;
        for (var k = 0; k < 4; k++) {
          totals[k] += part.unit[k] * delta;
        }
        mealKcal[part.meal] += kcal * delta;
        part.amount = next;
        moved = max(moved, (delta * kcal).abs());
      }
      if (moved < 0.05) break;
    }
  }

  static List<double> _mealCalories(List<_Part> parts, _Goal goal) {
    final kcal = List.filled(goal.mealTargets.length, 0.0);
    for (final p in parts) {
      kcal[p.meal] += p.unit[3] * p.amount;
    }
    return kcal;
  }

  /// Error below which a day of dishes is accepted as drawn: roughly
  /// calories within 2 % and each macro within 3 %. Above it,
  /// [_improveDay] swaps dishes.
  static const _closeEnough = 0.003;

  /// Best-improvement local search: replace one dish at a time by another
  /// recipe that the variety level allows for that slot, refit the day, and
  /// keep the change that lowers the error most. Used when the random draws
  /// miss the targets, so typical plans keep their variety.
  static double _improveDay(
    List<_Part> parts,
    _PlanContext plan,
    _History history,
    double error,
  ) {
    for (var round = 0; round < 4 && error > _closeEnough; round++) {
      List<_Part>? bestTrial;
      for (var i = 0; i < parts.length; i++) {
        final dish = parts[i].recipe;
        if (dish == null) continue;
        final slot = plan.slots[parts[i].meal];
        final others = {
          for (var j = 0; j < parts.length; j++)
            if (j != i && parts[j].recipe != null) parts[j].recipe!.id,
        };
        for (final recipe in _candidates(
          plan.byType[slot.type]!,
          plan.config,
          history.recipes[slot.type]!,
          history.uses,
          others,
        )) {
          if (recipe.id == dish.id) continue;
          final trial = [
            for (var j = 0; j < parts.length; j++)
              j == i
                  ? _Part.recipe(
                      parts[i].meal,
                      recipe,
                      _initialServings(recipe, slot, plan.config),
                    )
                  : parts[j].copy(),
          ];
          _fit(trial, plan.goal);
          final trialError = _error(trial, plan.goal);
          if (trialError < error - 1e-9) {
            error = trialError;
            bestTrial = trial;
          }
        }
      }
      if (bestTrial == null) break;
      parts.setAll(0, bestTrial);
    }
    return error;
  }

  /// Weight of each meal's distance to its calorie share, relative to the
  /// daily totals (weight 1 per macro, 2 for calories).
  static const _shareWeight = 0.25;

  /// Share of its slot's calories that a loose-food meal keeps (master).
  static const _mealBudget = (0.65, 1.35);

  static double _error(
    List<_Part> parts,
    _Goal goal, {
    _Totals fixed = _Totals.zero,
  }) {
    final totals = _Totals.ofParts(parts, fixed).values;
    var error = 0.0;
    for (var k = 0; k < 4; k++) {
      error += goal.factors[k] * pow(totals[k] - goal.targets[k], 2);
    }
    final mealKcal = _mealCalories(parts, goal);
    final present = {for (final p in parts) p.meal};
    for (final meal in present) {
      error +=
          goal.shareFactor * pow(mealKcal[meal] - goal.mealTargets[meal], 2);
    }
    return error;
  }

  /// The day is on target: calories within 3 % and each macro within 3 %
  /// (at least 5 g of protein or carbs, 3 g of fat), as master's tests ask.
  static bool _meets(
    List<_Part> parts,
    MealPlanConfig config, {
    _Totals fixed = _Totals.zero,
  }) => _onTarget(_Totals.ofItems(_items(parts), fixed), config);

  static bool _meetsContinuous(
    List<_Part> parts,
    MealPlanConfig config,
    _Totals fixed,
  ) => _onTarget(_Totals.ofParts(parts, fixed), config, margin: 0.7);

  static bool _onTarget(_Totals t, MealPlanConfig c, {double margin = 1}) {
    final kcal = c.targetCalories.toDouble();
    return (t.calories - kcal).abs() <= 0.03 * kcal * margin &&
        (t.protein - c.targetProtein).abs() <=
            max(5, 0.03 * c.targetProtein) * margin &&
        (t.carbs - c.targetCarbs).abs() <=
            max(5, 0.03 * c.targetCarbs) * margin &&
        (t.fat - c.targetFat).abs() <= max(3, 0.03 * c.targetFat) * margin;
  }

  // ─── Picks and variety ───────────────────────────────────────

  static Recipe _pick(
    List<Recipe> pool,
    _MealSlot slot,
    MealPlanConfig config,
    List<String> recent,
    Map<String, int> uses,
    Set<String> today,
    Random rng,
  ) {
    final candidates = _candidates(pool, config, recent, uses, today);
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

  /// Recipes the variety level allows for a slot, given the recipes already
  /// in the day ([today]) and the recent ones of the same meal type.
  static List<Recipe> _candidates(
    List<Recipe> pool,
    MealPlanConfig config,
    List<String> recent,
    Map<String, int> uses,
    Set<String> today,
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
    return candidates;
  }

  /// Master's pick of a loose food: favorites weigh three times as much and
  /// the variety level decides how often recent foods come back.
  static FoodItem _pickFood(
    List<FoodItem> pool,
    Set<String> favorites,
    List<String> recentlyUsed,
    String varietyLevel,
    Random rng,
  ) {
    List<FoodItem> candidates;
    switch (varietyLevel) {
      case 'low':
        // Preferir los ya usados (rotación pequeña)
        final recent = pool
            .where((f) => recentlyUsed.contains(f.name))
            .toList();
        candidates = recent.isNotEmpty && recentlyUsed.length >= 2
            ? recent
            : pool;
      case 'high':
        // Excluir lo usado recientemente
        final excluded = recentlyUsed.take(pool.length ~/ 2).toSet();
        candidates = pool.where((f) => !excluded.contains(f.name)).toList();
        if (candidates.isEmpty) candidates = pool;
      default: // medium
        final excluded = recentlyUsed.take(2).toSet();
        candidates = pool.where((f) => !excluded.contains(f.name)).toList();
        if (candidates.isEmpty) candidates = pool;
    }
    final weights = candidates
        .map((f) => favorites.contains(f.name) ? 3 : 1)
        .toList();
    var pick = rng.nextInt(weights.fold(0, (s, w) => s + w));
    var picked = candidates.last;
    for (var i = 0; i < candidates.length; i++) {
      pick -= weights[i];
      if (pick < 0) {
        picked = candidates[i];
        break;
      }
    }
    recentlyUsed.insert(0, picked.name);
    if (recentlyUsed.length > pool.length) recentlyUsed.removeLast();
    return picked;
  }

  static double _relativeError(double actual, double target) =>
      pow((actual - target) / max(target, 1), 2).toDouble();

  // ─── Output ──────────────────────────────────────────────────

  static DietDay _toDay(
    int dayNumber,
    List<_MealSlot> slots,
    List<_Part> parts,
  ) => DietDay(
    dayNumber: dayNumber,
    meals: [
      for (var i = 0; i < slots.length; i++)
        Meal(
          name: slots[i].name,
          items: _items(parts.where((p) => p.meal == i).toList()),
        ),
    ],
  );

  /// Dishes first, then loose foods named as in master: "Pavo a la plancha
  /// (150g)".
  static List<MealItem> _items(List<_Part> parts) => [
    for (final p in parts)
      if (p.recipe != null && p.amount > 0)
        MealItem.fromRecipe(p.recipe!, p.amount),
    for (final p in parts)
      if (p.food != null && p.amount > 0) p.toItem(),
  ];
}

/// One dish (in servings) or loose food (in grams) of a meal.
class _Part {
  final int meal;
  final Recipe? recipe;
  final FoodItem? food;

  /// Protein, carbs, fat and kcal per serving (dish) or per gram (food).
  final List<double> unit;
  final double low;
  final double high;

  /// Loose foods added to close a gap may drop out again.
  final bool optional;

  /// A side food of a loose-food meal (not its protein): it may drop out
  /// when nothing else gets the day on target.
  final bool side;
  String? method;
  double amount = 0;

  _Part.recipe(this.meal, Recipe this.recipe, this.amount)
    : food = null,
      unit = [recipe.protein, recipe.carbs, recipe.fat, recipe.calories],
      low = recipe.minServings,
      high = recipe.maxServings,
      optional = false,
      side = false,
      method = null;

  _Part.food(
    this.meal,
    FoodItem this.food, {
    required this.low,
    required this.high,
    this.optional = false,
    this.side = false,
    this.method,
  }) : recipe = null,
       unit = [
         food.proteinPer100g / 100,
         food.carbsPer100g / 100,
         food.fatPer100g / 100,
         food.caloriesPer100g / 100,
       ];

  _Part._copy(_Part p, {bool? optional})
    : meal = p.meal,
      recipe = p.recipe,
      food = p.food,
      unit = p.unit,
      low = p.low,
      high = p.high,
      optional = optional ?? p.optional,
      side = p.side,
      method = p.method,
      amount = p.amount;

  _Part copy() => _Part._copy(this);

  /// A copy whose side food may drop out.
  _Part relaxed() => _Part._copy(this, optional: optional || side);

  double bound(double value) {
    if (optional && value < low / 2) return 0;
    return value.clamp(low, high).toDouble();
  }

  /// [bound] that also keeps the meal's calories within a budget, given the
  /// calories of the rest of the meal ([others]).
  double boundInMeal(
    double value, {
    required double others,
    required double minKcal,
    required double maxKcal,
  }) {
    final kcal = unit[3];
    if (optional && value < low / 2 && others >= minKcal) return 0;
    var lower = max(low, (minKcal - others) / kcal);
    var upper = min(high, (maxKcal - others) / kcal);
    if (lower > high) lower = high;
    if (upper < low) {
      if (optional) return 0;
      upper = low;
    }
    if (lower > upper) lower = upper;
    return value.clamp(lower, upper).toDouble();
  }

  /// [value] on the 5 g grid of loose foods, within the limits.
  double roundedAmount(double value) {
    final bounded = bound(value);
    if (bounded == 0) return 0;
    return ((bounded / _foodStep).round() * _foodStep)
        .clamp(low, high)
        .toDouble();
  }

  bool contains(FoodItem item) =>
      food?.id == item.id ||
      (recipe?.ingredients.any((i) => i.food.id == item.id) ?? false);

  bool has(FoodCategory category) =>
      food?.category == category ||
      (recipe?.ingredients.any((i) => i.food.category == category) ?? false);

  MealItem toItem() {
    final f = food!;
    final grams = amount;
    final label = method == null ? f.name : '${f.name} $method';
    return MealItem(
      '$label (${grams.round()}g)',
      f.carbsForGrams(grams),
      f.proteinForGrams(grams),
      f.fatForGrams(grams),
      f.caloriesForGrams(grams),
      grams: grams,
      foodId: f.id,
    );
  }
}

/// Daily targets and weights of the error the fitting minimizes.
class _Goal {
  final List<double> targets;
  final List<double> factors;
  final double shareFactor;
  final List<double> mealTargets;

  /// Whether loose-food meals keep master's calorie budget.
  final bool budgets;

  factory _Goal(MealPlanConfig c, List<_MealSlot> slots) {
    final targets = [
      c.targetProtein,
      c.targetCarbs,
      c.targetFat,
      c.targetCalories.toDouble(),
    ];
    const weights = [1.0, 1.0, 1.0, 2.0];
    return _Goal._(
      targets,
      [for (var k = 0; k < 4; k++) weights[k] / pow(max(targets[k], 1), 2)],
      MealPlanner._shareWeight / pow(max(targets[3], 1), 2),
      [for (final s in slots) s.calorieFraction * targets[3]],
      true,
    );
  }

  const _Goal._(
    this.targets,
    this.factors,
    this.shareFactor,
    this.mealTargets,
    this.budgets,
  );

  /// The same goal with meals freer to stray from their share of the day.
  _Goal relaxed(double shareWeight) => _Goal._(
    targets,
    factors,
    shareWeight / pow(max(targets[3], 1), 2),
    mealTargets,
    false,
  );
}

/// Validated config plus the compatible recipes for each meal type and the
/// compatible loose foods.
class _PlanContext {
  final MealPlanConfig config;
  final List<_MealSlot> slots;
  final Map<MealType, List<Recipe>> byType;
  final List<FoodItem> foods;
  final Map<FoodCategory, List<FoodItem>> byCategory;

  /// Favorites that no compatible dish contains: they join as loose foods.
  final List<FoodItem> favoriteExtras;
  final _Goal goal;

  factory _PlanContext(
    MealPlanConfig config,
    List<Recipe>? recipes, {
    bool strict = true,
  }) {
    MealPlanner._validateTargets(config);
    final slots = _slotConfigs[config.mealsPerDay]!;
    final pool = MealPlanner.compatibleRecipes(config, recipes: recipes);
    final byType = {
      for (final type in MealType.values)
        type: pool.where((r) => r.mealTypes.contains(type)).toList(),
    };
    final foods = MealPlanner.compatibleFoods(config);
    final byCategory = <FoodCategory, List<FoodItem>>{};
    for (final food in foods) {
      byCategory.putIfAbsent(food.category, () => []).add(food);
    }
    bool any(FoodCategory c) => byCategory[c]?.isNotEmpty ?? false;
    bool canCompose(_LooseKind kind) => switch (kind) {
      _LooseKind.breakfast =>
        any(FoodCategory.protein) ||
            any(FoodCategory.dairy) ||
            any(FoodCategory.fruit) ||
            (byCategory[FoodCategory.carb] ?? const []).any(
              (f) => _breakfastCarbs.contains(f.name),
            ),
      _LooseKind.snack =>
        any(FoodCategory.fruit) ||
            any(FoodCategory.fat) ||
            any(FoodCategory.dairy),
      _ =>
        any(FoodCategory.protein) ||
            any(FoodCategory.carb) ||
            any(FoodCategory.vegetable) ||
            any(FoodCategory.fat),
    };
    final missing = slots
        .where((s) => byType[s.type]!.isEmpty && !canCompose(s.loose))
        .toList();
    if (strict && missing.isNotEmpty) {
      throw NoCompatibleRecipesException(missing.map((s) => s.name).toList());
    }
    final inDishes = {
      for (final r in pool)
        for (final i in r.ingredients) i.food.id,
    };
    return _PlanContext._(config, slots, byType, foods, byCategory, [
      for (final food in foods)
        if (config.favorites.contains(food.name) && !inDishes.contains(food.id))
          food,
    ], _Goal(config, slots));
  }

  const _PlanContext._(
    this.config,
    this.slots,
    this.byType,
    this.foods,
    this.byCategory,
    this.favoriteExtras,
    this.goal,
  );
}

/// Recent picks of loose foods for master's variety rules.
class _Recent {
  final List<String> proteins;
  final List<String> carbs;
  final List<String> veggies;

  _Recent(this.proteins, this.carbs, this.veggies);
}

/// What earlier days used, for variety.
class _History {
  final recipes = {for (final type in MealType.values) type: <String>[]};
  final uses = <String, int>{};
  final looseUses = <String, int>{};
  final _proteins = <String>[];
  final _carbs = <String>[];
  final _veggies = <String>[];

  _Recent recent() =>
      _Recent(List.of(_proteins), List.of(_carbs), List.of(_veggies));

  void _rememberRecipe(String id, MealType type) {
    recipes[type]!.insert(0, id);
    uses.update(id, (n) => n + 1, ifAbsent: () => 1);
  }

  void _rememberFood(FoodItem food) {
    looseUses.update(food.id, (n) => n + 1, ifAbsent: () => 1);
    switch (food.category) {
      case FoodCategory.protein:
        _proteins.insert(0, food.name);
      case FoodCategory.carb:
        _carbs.insert(0, food.name);
      case FoodCategory.vegetable:
        _veggies.insert(0, food.name);
      default:
        break;
    }
  }

  void addDay(List<_MealSlot> slots, List<_Part> parts) {
    for (final p in parts) {
      if (p.recipe != null) _rememberRecipe(p.recipe!.id, slots[p.meal].type);
      if (p.food != null) _rememberFood(p.food!);
    }
  }

  /// Count what existing days used, oldest first, so that the last day in
  /// [days] is the most recent one. Plans saved before 1.0.7 name their
  /// foods only in the item text.
  void seed(List<_MealSlot> slots, List<DietDay> days) {
    final typeByName = {for (final s in slots) s.name: s.type};
    for (final day in days) {
      for (final meal in day.meals) {
        final type = typeByName[meal.name];
        for (final item in meal.items) {
          final id = item.recipeId;
          if (id != null) {
            if (type != null) _rememberRecipe(id, type);
            continue;
          }
          final food = item.foodId != null
              ? foodById[item.foodId]
              : foodByName[MealPlanner._baseFoodName(item.name)];
          if (food != null) _rememberFood(food);
        }
      }
    }
  }
}

/// Macro totals.
class _Totals {
  final double protein;
  final double carbs;
  final double fat;
  final double calories;

  const _Totals(this.protein, this.carbs, this.fat, this.calories);

  static const zero = _Totals(0, 0, 0, 0);

  factory _Totals.ofParts(List<_Part> parts, [_Totals fixed = _Totals.zero]) {
    final v = fixed.values;
    for (final p in parts) {
      for (var k = 0; k < 4; k++) {
        v[k] += p.unit[k] * p.amount;
      }
    }
    return _Totals(v[0], v[1], v[2], v[3]);
  }

  /// Totals as the plan shows them (rounded kcal per ingredient).
  factory _Totals.ofItems(
    List<MealItem> items, [
    _Totals fixed = _Totals.zero,
  ]) => _Totals(
    items.fold(fixed.protein, (s, i) => s + i.protein),
    items.fold(fixed.carbs, (s, i) => s + i.carbs),
    items.fold(fixed.fat, (s, i) => s + i.fat),
    items.fold(fixed.calories, (s, i) => s + i.calories),
  );

  List<double> get values => [protein, carbs, fat, calories];

  factory _Totals.ofMeals(List<Meal> meals) => _Totals(
    meals.fold(0, (s, m) => s + m.totalProtein),
    meals.fold(0, (s, m) => s + m.totalCarbs),
    meals.fold(0, (s, m) => s + m.totalFat),
    meals.fold(0, (s, m) => s + m.totalCalories),
  );
}

List<String> getMealSlotNames(int mealsPerDay) =>
    (_slotConfigs[mealsPerDay] ?? _slotConfigs[5]!).map((s) => s.name).toList();
