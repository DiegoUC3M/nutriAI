import 'dart:math';

import '../data/food_database.dart';
import '../screens/nutrition/nutrition_flow_screen.dart';

// ─── Configuración de entrada ────────────────────────────────────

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

  factory MealPlanConfig.fromJson(Map<String, dynamic> json) => MealPlanConfig(
    targetProtein: (json['targetProtein'] as num).toDouble(),
    targetCarbs: (json['targetCarbs'] as num).toDouble(),
    targetFat: (json['targetFat'] as num).toDouble(),
    days: json['days'] as int,
    mealsPerDay: json['mealsPerDay'] as int,
    varietyLevel: json['varietyLevel'] as String,
    favorites: Set<String>.from(json['favorites'] as List),
    allergies: Set<String>.from(json['allergies'] as List),
    allergyExceptions: Set<String>.from(json['allergyExceptions'] as List),
    disliked: Set<String>.from(json['disliked'] as List),
  );
}

// ─── Tipos internos ──────────────────────────────────────────────

enum _MealType { breakfast, snack, mainMeal, lightDinner }

class _MealSlot {
  final String name;
  final double calorieFraction;
  final _MealType type;

  const _MealSlot(this.name, this.calorieFraction, this.type);
}

typedef _MealBudget = ({int index, double minCalories, double maxCalories});

class _Portion {
  static const stepGrams = 5.0;
  static const calorieWeight = 0.75;

  final FoodItem food;
  final List<double> perStep;
  final bool optional;
  final int maxSteps;
  final int minServingSteps;
  late _MealBudget budget;
  int steps;

  _Portion(
    this.food,
    double grams, {
    this.optional = false,
    double? maxGrams,
    double? minGrams,
  })  : perStep = [
        food.proteinForGrams(stepGrams) * 4,
        food.carbsForGrams(stepGrams) * 4,
        food.fatForGrams(stepGrams) * 9,
        food.caloriesPer100g * (stepGrams / 100) * calorieWeight,
      ],
      maxSteps = min(
        switch (food.category) {
          FoodCategory.fat => 12,
          FoodCategory.protein => 70,
          _ => 50,
        },
        maxGrams == null ? 70 : (maxGrams / stepGrams).floor(),
      ),
      minServingSteps = max(
        food.category == FoodCategory.fat ? 1 : 4,
        minGrams == null ? 0 : (minGrams / stepGrams).ceil(),
      ),
      steps = (grams / stepGrams).round() {
    if (!optional) steps = steps.clamp(min(minServingSteps, maxSteps), maxSteps);
  }

  double get grams => steps * stepGrams;
  double get caloriesPerStep => food.caloriesPer100g * (stepGrams / 100);
}

// Métodos de cocción para dar variedad a los nombres
const _cookingMethods = [
  'a la plancha',
  'al horno',
  'a la parrilla',
  'salteado',
  'al vapor',
];

// ─── Configuración de slots según nº de comidas ──────────────────

const _slotConfigs = <int, List<_MealSlot>>{
  3: [
    _MealSlot('Desayuno', 0.30, _MealType.breakfast),
    _MealSlot('Almuerzo', 0.40, _MealType.mainMeal),
    _MealSlot('Cena', 0.30, _MealType.lightDinner),
  ],
  4: [
    _MealSlot('Desayuno', 0.25, _MealType.breakfast),
    _MealSlot('Almuerzo', 0.35, _MealType.mainMeal),
    _MealSlot('Merienda', 0.10, _MealType.snack),
    _MealSlot('Cena', 0.30, _MealType.lightDinner),
  ],
  5: [
    _MealSlot('Desayuno', 0.25, _MealType.breakfast),
    _MealSlot('Media mañana', 0.10, _MealType.snack),
    _MealSlot('Almuerzo', 0.30, _MealType.mainMeal),
    _MealSlot('Merienda', 0.10, _MealType.snack),
    _MealSlot('Cena', 0.25, _MealType.lightDinner),
  ],
  6: [
    _MealSlot('Desayuno', 0.20, _MealType.breakfast),
    _MealSlot('Media mañana', 0.10, _MealType.snack),
    _MealSlot('Almuerzo', 0.28, _MealType.mainMeal),
    _MealSlot('Merienda', 0.10, _MealType.snack),
    _MealSlot('Pre-cena', 0.07, _MealType.snack),
    _MealSlot('Cena', 0.25, _MealType.lightDinner),
  ],
};

// Alimentos aptos para desayuno
const _breakfastCarbs = {
  'Avena', 'Pan integral', 'Tortillas', 'Pan de centeno', 'Tortitas de arroz',
};
const _breakfastProteins = {'Huevos', 'Pavo', 'Claras de huevo'};

// En el desayuno, el cereal no pasa de 2,5 raciones y la proteína no baja
// de media ración (ni de una unidad, como un huevo).
const _breakfastCarbMaxServings = 2.5;
const _breakfastProteinMinServings = 0.5;

// ─── Generador principal ─────────────────────────────────────────

class MealPlanner {
  static List<DietDay> generate(MealPlanConfig config, {Random? random}) {
    final rng = random ?? Random();
    final slots = _slotConfigs[config.mealsPerDay] ?? _slotConfigs[5]!;
    final pool = _filterPool(config);

    // Tracking para variedad
    final recentProteins = <String>[];
    final recentCarbs = <String>[];
    final recentVeggies = <String>[];

    final days = <DietDay>[];

    for (int d = 0; d < config.days; d++) {
      days.add(_buildDay(
        dayNumber: d + 1,
        slots: slots,
        pool: pool,
        config: config,
        rng: rng,
        recentProteins: recentProteins,
        recentCarbs: recentCarbs,
        recentVeggies: recentVeggies,
      ));
    }

    return days;
  }

  static DietDay generateDay(
    MealPlanConfig config, {
    required int dayNumber,
    DietDay? previousDay,
    List<DietDay> recentDays = const [],
    Random? random,
  }) {
    final rng = random ?? Random();
    final slots = _slotConfigs[config.mealsPerDay] ?? _slotConfigs[5]!;
    final pool = _filterPool(config);
    final previousSignature =
        previousDay == null ? null : _daySignature(previousDay);

    final seededProteins = <String>[];
    final seededCarbs = <String>[];
    final seededVeggies = <String>[];
    _seedRecentFromDays(
      recentDays,
      seededProteins,
      seededCarbs,
      seededVeggies,
    );

    late DietDay candidate;
    const maxAttempts = 5;
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      candidate = _buildDay(
        dayNumber: dayNumber,
        slots: slots,
        pool: pool,
        config: config,
        rng: rng,
        recentProteins: List<String>.of(seededProteins),
        recentCarbs: List<String>.of(seededCarbs),
        recentVeggies: List<String>.of(seededVeggies),
      );
      if (previousSignature == null ||
          _daySignature(candidate) != previousSignature) {
        return candidate;
      }
    }
    return candidate;
  }

  /// Replaces only `day.meals[mealIndex]`, keeping the rest of the day, and
  /// picks the candidate whose day totals land closest to the targets.
  /// Returns null when no different meal can be built.
  static DietDay? regenerateMeal(
    MealPlanConfig config, {
    required DietDay day,
    required int mealIndex,
    List<DietDay> recentDays = const [],
    Random? random,
  }) {
    if (mealIndex < 0 || mealIndex >= day.meals.length) return null;
    final rng = random ?? Random();
    final slots = _slotConfigs[config.mealsPerDay] ?? _slotConfigs[5]!;
    final current = day.meals[mealIndex];
    if (slots.length != day.meals.length ||
        slots[mealIndex].name != current.name) {
      return null;
    }
    final pool = _filterPool(config);
    final otherMeals = DietDay(
      dayNumber: day.dayNumber,
      meals: [
        for (var i = 0; i < day.meals.length; i++)
          if (i != mealIndex) day.meals[i],
      ],
    );
    final seededProteins = <String>[];
    final seededCarbs = <String>[];
    final seededVeggies = <String>[];
    _seedRecentFromDays(
      [...recentDays, otherMeals],
      seededProteins,
      seededCarbs,
      seededVeggies,
    );

    final currentSignature = _mealSignature(current);
    DietDay? best;
    var bestError = double.infinity;
    const attempts = 8;
    for (var attempt = 0; attempt < attempts; attempt++) {
      // Low variety may limit picks to foods the current meal already uses;
      // if the seeded attempts found nothing new, retry without that history.
      final seeded = best != null || attempt < attempts ~/ 2;
      final candidate = _buildDay(
        dayNumber: day.dayNumber,
        slots: slots,
        pool: pool,
        config: config,
        rng: rng,
        recentProteins: seeded ? List<String>.of(seededProteins) : [],
        recentCarbs: seeded ? List<String>.of(seededCarbs) : [],
        recentVeggies: seeded ? List<String>.of(seededVeggies) : [],
      ).meals[mealIndex];
      if (candidate.items.isEmpty ||
          _mealSignature(candidate) == currentSignature) {
        continue;
      }
      final updated = DietDay(
        dayNumber: day.dayNumber,
        meals: List<Meal>.of(day.meals)..[mealIndex] = candidate,
      );
      final error = _relativeError(updated.totalProtein, config.targetProtein) +
          _relativeError(updated.totalCarbs, config.targetCarbs) +
          _relativeError(updated.totalFat, config.targetFat);
      if (error < bestError) {
        best = updated;
        bestError = error;
      }
    }
    return best;
  }

  static double _relativeError(double value, double target) {
    if (target <= 0) return 0;
    final delta = (value - target) / target;
    return delta * delta;
  }

  static String _mealSignature(Meal meal) =>
      (meal.items.map((i) => _baseFoodName(i.name)).toList()..sort()).join('|');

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

  static void _seedRecentFromDays(
    List<DietDay> days,
    List<String> recentProteins,
    List<String> recentCarbs,
    List<String> recentVeggies,
  ) {
    for (final day in days) {
      for (final meal in day.meals) {
        for (final item in meal.items) {
          final food = foodByName[_baseFoodName(item.name)];
          if (food == null) continue;
          switch (food.category) {
            case FoodCategory.protein:
              recentProteins.insert(0, food.name);
            case FoodCategory.carb:
              recentCarbs.insert(0, food.name);
            case FoodCategory.vegetable:
              recentVeggies.insert(0, food.name);
            default:
              break;
          }
        }
      }
    }
  }

  static List<FoodItem> _filterPool(MealPlanConfig config) {
    return foodDatabase.where((food) {
      if (food.allergenTags.any((tag) => config.allergies.contains(tag))) {
        if (!config.allergyExceptions.contains(food.name)) return false;
      }
      if (config.disliked.contains(food.name)) return false;
      return true;
    }).toList();
  }

  static DietDay _buildDay({
    required int dayNumber,
    required List<_MealSlot> slots,
    required List<FoodItem> pool,
    required MealPlanConfig config,
    required Random rng,
    required List<String> recentProteins,
    required List<String> recentCarbs,
    required List<String> recentVeggies,
  }) {
    final proteins = pool.where((f) => f.category == FoodCategory.protein).toList();
    final carbs = pool.where((f) => f.category == FoodCategory.carb).toList();
    final fats = pool.where((f) => f.category == FoodCategory.fat).toList();
    final veggies = pool.where((f) => f.category == FoodCategory.vegetable).toList();
    final fruits = pool.where((f) => f.category == FoodCategory.fruit).toList();
    final dairy = pool.where((f) => f.category == FoodCategory.dairy).toList();

    final portionsByMeal = <List<_Portion>>[];

    for (final slot in slots) {
      final selections = <(FoodItem, double)>[];

      switch (slot.type) {
        case _MealType.breakfast:
          _composeBreakfast(
            selections, proteins, carbs, fats, fruits, dairy,
            config, rng, recentCarbs,
          );
        case _MealType.snack:
          _composeSnack(selections, fats, fruits, dairy, config, rng);
        case _MealType.mainMeal:
          _composeMainMeal(
            selections, proteins, carbs, fats, veggies,
            config, rng, recentProteins, recentCarbs, recentVeggies,
          );
        case _MealType.lightDinner:
          _composeLightDinner(
            selections, proteins, carbs, fats, veggies,
            config, rng, recentProteins, recentVeggies,
          );
      }

      portionsByMeal.add(_initialPortions(
        selections, config.targetCalories * slot.calorieFraction, slot.type,
      ));
    }

    _fitDailyTargets(portionsByMeal, slots, pool, config);
    final meals = [
      for (var i = 0; i < slots.length; i++)
        Meal(
          name: slots[i].name,
          items: [
            for (final portion in portionsByMeal[i])
              if (portion.steps > 0) _makeItem(portion, slots[i].type, rng),
          ],
        ),
    ];
    return DietDay(dayNumber: dayNumber, meals: meals);
  }

  static String _daySignature(DietDay day) {
    return day.meals
        .map((m) => '${m.name}:${m.items.map((i) => i.name).join('|')}')
        .join('||');
  }

  // ─── Composición por tipo de comida ──────────────────────────

  static void _composeBreakfast(
    List<(FoodItem, double)> selections,
    List<FoodItem> proteins, List<FoodItem> carbs,
    List<FoodItem> fats, List<FoodItem> fruits, List<FoodItem> dairy,
    MealPlanConfig config, Random rng, List<String> recentCarbs,
  ) {
    // Un solo cereal de desayuno. Si no queda ninguno apto (alergias o
    // descartes), no se pone arroz ni quinoa: los hidratos salen de la fruta.
    final bkCarbs = carbs.where((f) => _breakfastCarbs.contains(f.name)).toList();
    if (bkCarbs.isNotEmpty) {
      selections.add((_pick(bkCarbs, config.favorites, recentCarbs, config.varietyLevel, rng), 0));
    }

    // Proteína de desayuno
    final bkProts = proteins.where((f) => _breakfastProteins.contains(f.name)).toList();
    if (bkProts.isNotEmpty) {
      selections.add((_pick(bkProts, config.favorites, [], config.varietyLevel, rng), 0));
    } else if (proteins.isNotEmpty) {
      selections.add((_pick(proteins, config.favorites, [], config.varietyLevel, rng), 0));
    }

    // Fruta o lácteo (sin cereal, siempre fruta)
    if (dairy.isNotEmpty && rng.nextBool()) {
      selections.add((_pick(dairy, config.favorites, [], config.varietyLevel, rng), 0));
      if (bkCarbs.isEmpty && fruits.isNotEmpty) {
        selections.add((_pick(fruits, config.favorites, [], config.varietyLevel, rng), 0));
      }
    } else if (fruits.isNotEmpty) {
      selections.add((_pick(fruits, config.favorites, [], config.varietyLevel, rng), 0));
    }

    // Rellenar defaultServingG
    for (int i = 0; i < selections.length; i++) {
      selections[i] = (selections[i].$1, selections[i].$1.defaultServingG);
    }
  }

  static void _composeSnack(
    List<(FoodItem, double)> selections,
    List<FoodItem> fats, List<FoodItem> fruits, List<FoodItem> dairy,
    MealPlanConfig config, Random rng,
  ) {
    // Un snack: fruta, grasa o lácteo
    final options = <List<FoodItem>>[
      if (fruits.isNotEmpty) fruits,
      if (fats.isNotEmpty) fats,
      if (dairy.isNotEmpty) dairy,
    ];
    if (options.isNotEmpty) {
      final chosen = options[rng.nextInt(options.length)];
      selections.add((_pick(chosen, config.favorites, [], config.varietyLevel, rng), 0));
    }

    for (int i = 0; i < selections.length; i++) {
      selections[i] = (selections[i].$1, selections[i].$1.defaultServingG);
    }
  }

  static void _composeMainMeal(
    List<(FoodItem, double)> selections,
    List<FoodItem> proteins, List<FoodItem> carbs,
    List<FoodItem> fats, List<FoodItem> veggies,
    MealPlanConfig config, Random rng,
    List<String> recentP, List<String> recentC, List<String> recentV,
  ) {
    if (proteins.isNotEmpty) {
      selections.add((_pick(proteins, config.favorites, recentP, config.varietyLevel, rng), 0));
    }
    if (carbs.isNotEmpty) {
      selections.add((_pick(carbs, config.favorites, recentC, config.varietyLevel, rng), 0));
    }
    if (veggies.isNotEmpty) {
      selections.add((_pick(veggies, config.favorites, recentV, config.varietyLevel, rng), 0));
    }
    if (fats.isNotEmpty) {
      // Aceite de oliva como grasa de cocción preferida
      final olive = fats.where((f) => f.name == 'Aceite de oliva').toList();
      selections.add((olive.isNotEmpty ? olive.first : fats[rng.nextInt(fats.length)], 0));
    }

    for (int i = 0; i < selections.length; i++) {
      selections[i] = (selections[i].$1, selections[i].$1.defaultServingG);
    }
  }

  static void _composeLightDinner(
    List<(FoodItem, double)> selections,
    List<FoodItem> proteins, List<FoodItem> carbs,
    List<FoodItem> fats, List<FoodItem> veggies,
    MealPlanConfig config, Random rng,
    List<String> recentP, List<String> recentV,
  ) {
    if (proteins.isNotEmpty) {
      selections.add((_pick(proteins, config.favorites, recentP, config.varietyLevel, rng), 0));
    }
    if (veggies.isNotEmpty) {
      selections.add((_pick(veggies, config.favorites, recentV, config.varietyLevel, rng), 0));
      // Segunda verdura para cenas
      if (veggies.length > 1) {
        final first = selections.last.$1.name;
        final others = veggies.where((f) => f.name != first).toList();
        if (others.isNotEmpty) {
          selections.add((_pick(others, config.favorites, [], config.varietyLevel, rng), 0));
        }
      }
    }
    // Carb ligero (porción reducida)
    if (carbs.isNotEmpty) {
      selections.add((_pick(carbs, config.favorites, [], config.varietyLevel, rng), 0));
    }
    if (fats.isNotEmpty) {
      final olive = fats.where((f) => f.name == 'Aceite de oliva').toList();
      selections.add((olive.isNotEmpty ? olive.first : fats[rng.nextInt(fats.length)], 0));
    }

    for (int i = 0; i < selections.length; i++) {
      final food = selections[i].$1;
      final serving = food.category == FoodCategory.carb
          ? food.defaultServingG * 0.6 // Menos carbs en la cena
          : food.defaultServingG;
      selections[i] = (food, serving);
    }
  }

  // ─── Escalado de porciones ───────────────────────────────────

  static List<_Portion> _initialPortions(
    List<(FoodItem, double)> selections,
    double targetCal,
    _MealType type,
  ) {
    final currentCal = selections.fold(
        0.0, (s, e) => s + e.$1.caloriesForGrams(e.$2));
    final scale = (targetCal / max(currentCal, 1.0)).clamp(0.3, 3.0);
    return [
      for (final (food, grams) in selections)
        _portionFor(food, grams * scale, type),
    ];
  }

  static _Portion _portionFor(
    FoodItem food,
    double grams,
    _MealType type, {
    bool optional = false,
  }) {
    if (type == _MealType.snack && optional) {
      return _Portion(food, grams, optional: true, maxGrams: food.defaultServingG);
    }
    if (type != _MealType.breakfast) {
      return _Portion(food, grams, optional: optional);
    }
    return switch (food.category) {
      FoodCategory.carb => _Portion(
          food, grams, optional: optional,
          maxGrams: food.defaultServingG * _breakfastCarbMaxServings,
        ),
      FoodCategory.protein => _Portion(
          food, grams, optional: optional,
          minGrams: max(
            food.defaultServingG * _breakfastProteinMinServings,
            food.gramsPerUnit ?? 0,
          ),
        ),
      _ => _Portion(food, grams, optional: optional),
    };
  }

  static MealItem _makeItem(_Portion portion, _MealType type, Random rng) {
    final food = portion.food;
    final grams = portion.grams;
    return MealItem(
      _formatItemName(food, grams, type, rng),
      food.carbsForGrams(grams),
      food.proteinForGrams(grams),
      food.fatForGrams(grams),
      food.caloriesForGrams(grams),
      grams: grams,
    );
  }

  static String _formatItemName(
      FoodItem food, double grams, _MealType type, Random rng) {
    final g = grams.round();
    // Añadir método de cocción a proteínas y verduras en comidas principales
    if ((type == _MealType.mainMeal || type == _MealType.lightDinner) &&
        (food.category == FoodCategory.protein ||
            food.category == FoodCategory.vegetable)) {
      final method = _cookingMethods[rng.nextInt(_cookingMethods.length)];
      return '${food.name} $method (${g}g)';
    }
    return '${food.name} (${g}g)';
  }

  static void _fitDailyTargets(
    List<List<_Portion>> meals,
    List<_MealSlot> slots,
    List<FoodItem> pool,
    MealPlanConfig config,
  ) {
    // Use energy-equivalent macro errors, with a lower weight for database kcal.
    final remaining = [
      config.targetProtein * 4,
      config.targetCarbs * 4,
      config.targetFat * 9,
      config.targetCalories * _Portion.calorieWeight,
      for (final _ in meals) 0.0,
    ];
    final budgets = [
      for (var i = 0; i < meals.length; i++)
        _mealBudget(i, meals[i], slots[i], config.targetCalories),
    ];
    for (var i = 0; i < meals.length; i++) {
      for (final portion in meals[i]) {
        portion.budget = budgets[i];
      }
    }
    final portions = meals.expand((meal) => meal).toList();
    for (final portion in portions) {
      _subtractSteps(remaining, portion, portion.steps);
    }
    _fitPortions(portions, remaining);

    // One extra per meal can address a deficit or displace a source of excess.
    final availableMeals = List.generate(meals.length, (i) => i);
    while (availableMeals.isNotEmpty &&
        (remaining[0].abs() > 20 ||
            remaining[1].abs() > 20 ||
            remaining[2].abs() > 45)) {
      final hasExcess = remaining[0] < -20 ||
          remaining[1] < -20 ||
          remaining[2] < -45;
      final originalSteps = [for (final portion in portions) portion.steps];
      _Portion? best;
      var bestSteps = 0;
      var bestMeal = -1;
      var bestGain = 0.0;
      List<int>? bestAdjustedSteps;
      availableMeals.sort((a, b) {
        final aGap = config.targetCalories * slots[a].calorieFraction -
            remaining[budgets[a].index];
        final bGap = config.targetCalories * slots[b].calorieFraction -
            remaining[budgets[b].index];
        final byGap = bGap.compareTo(aGap);
        return byGap == 0 ? a.compareTo(b) : byGap;
      });
      for (final food in pool) {
        for (final meal in availableMeals) {
          final type = slots[meal].type;
          if (!_canSupplement(food, type, pool, meals[meal]) ||
              meals[meal].any((portion) => portion.food == food)) {
            continue;
          }
          final candidate = _portionFor(food, 0, type, optional: true)
            ..budget = budgets[meal];
          final maxSteps = _mealStepLimits(candidate, remaining).$2;
          if (maxSteps < candidate.minServingSteps) continue;
          final trial = [...remaining];
          if (hasExcess) {
            candidate.steps = (food.defaultServingG / _Portion.stepGrams)
                .round()
                .clamp(candidate.minServingSteps, maxSteps);
          } else {
            candidate.steps = _bestChange(candidate, remaining);
          }
          _subtractSteps(trial, candidate, candidate.steps);
          if (hasExcess) {
            _fitPortions([...portions, candidate], trial, maxPasses: 16);
          }
          final gain = _squaredError(remaining) - _squaredError(trial);
          final winsTie = best?.food != food && config.favorites.contains(food.name);
          if (candidate.steps > 0 && gain > 0 &&
              (gain > bestGain || gain == bestGain && winsTie)) {
            best = candidate;
            bestSteps = candidate.steps;
            bestMeal = meal;
            bestGain = gain;
            if (hasExcess) {
              bestAdjustedSteps = [for (final portion in portions) portion.steps];
            }
          }
          if (hasExcess) {
            for (var i = 0; i < portions.length; i++) {
              portions[i].steps = originalSteps[i];
            }
          }
        }
      }
      if (best == null) break;
      if (bestAdjustedSteps != null) {
        for (var i = 0; i < portions.length; i++) {
          final portion = portions[i];
          _subtractSteps(remaining, portion, bestAdjustedSteps[i] - portion.steps);
          portion.steps = bestAdjustedSteps[i];
        }
      }
      best.steps = bestSteps;
      _subtractSteps(remaining, best, bestSteps);
      meals[bestMeal].add(best);
      availableMeals.remove(bestMeal);
      portions.add(best);
      _fitPortions(portions, remaining);
    }
  }

  static bool _canSupplement(
    FoodItem food,
    _MealType type,
    List<FoodItem> pool,
    List<_Portion> meal,
  ) {
    final category = food.category;
    switch (type) {
      case _MealType.breakfast:
        return switch (category) {
          FoodCategory.protein => _breakfastProteins.contains(food.name) ||
              !pool.any((food) => _breakfastProteins.contains(food.name)),
          // Nunca dos cereales en el desayuno, ni arroz o quinoa.
          FoodCategory.carb => _breakfastCarbs.contains(food.name) &&
              !meal.any((portion) => portion.food.category == FoodCategory.carb),
          FoodCategory.fruit || FoodCategory.dairy => true,
          _ => false,
        };
      case _MealType.snack:
        return category == FoodCategory.fruit ||
            category == FoodCategory.dairy ||
            category == FoodCategory.fat;
      case _MealType.mainMeal:
      case _MealType.lightDinner:
        return category == FoodCategory.protein ||
            category == FoodCategory.carb ||
            category == FoodCategory.vegetable ||
            category == FoodCategory.fat;
    }
  }

  static double _squaredError(List<double> remaining) =>
      remaining.take(4).fold(0.0, (sum, value) => sum + value * value);

  static _MealBudget _mealBudget(
    int index,
    List<_Portion> portions,
    _MealSlot slot,
    int dailyCalories,
  ) {
    final target = dailyCalories * slot.calorieFraction;
    final initial = portions.fold(
      0.0, (sum, portion) => sum + portion.steps * portion.caloriesPerStep,
    );
    final oilOnlySnack = slot.type == _MealType.snack &&
        portions.every((portion) =>
            portion.food.category == FoodCategory.fat &&
            portion.food.defaultUnit == 'ml');
    return (
      index: 4 + index,
      minCalories: oilOnlySnack ? 0.0 : min(initial, 0.65 * target),
      maxCalories: max(initial, 1.35 * target),
    );
  }

  static (int, int) _mealStepLimits(_Portion portion, List<double> remaining) {
    final budget = portion.budget;
    final calorieStep = portion.caloriesPerStep;
    if (calorieStep <= 0) return (0, portion.maxSteps);
    final otherCalories = remaining[budget.index] - portion.steps * calorieStep;
    final lower = ((budget.minCalories - otherCalories) / calorieStep - 1e-9).ceil();
    final upper = ((budget.maxCalories - otherCalories) / calorieStep + 1e-9).floor();
    return (max(0, lower), min(portion.maxSteps, upper));
  }

  static void _fitPortions(
    List<_Portion> portions,
    List<double> remaining, {
    int maxPasses = 60,
  }) {
    for (var pass = 0; pass < maxPasses; pass++) {
      var changed = false;
      for (final portion in portions) {
        final change = _bestChange(portion, remaining);
        if (change == 0) continue;
        portion.steps += change;
        _subtractSteps(remaining, portion, change);
        changed = true;
      }
      if (!changed) break;
    }
  }

  static int _bestChange(_Portion portion, List<double> remaining) {
    var dot = 0.0;
    var square = 0.0;
    for (var i = 0; i < portion.perStep.length; i++) {
      final step = portion.perStep[i];
      dot += remaining[i] * step;
      square += step * step;
    }
    if (square == 0) return 0;
    final idealSteps = portion.steps + dot / square;
    final (mealMin, mealMax) = _mealStepLimits(portion, remaining);
    final minSteps = max(mealMin, portion.minServingSteps);
    if (portion.optional && mealMin == 0 &&
        (mealMax < minSteps || idealSteps <= minSteps / 2)) {
      return -portion.steps;
    }
    return idealSteps.round().clamp(minSteps, mealMax) - portion.steps;
  }

  static void _subtractSteps(List<double> remaining, _Portion portion, int steps) {
    for (var i = 0; i < portion.perStep.length; i++) {
      remaining[i] -= portion.perStep[i] * steps;
    }
    remaining[portion.budget.index] += portion.caloriesPerStep * steps;
  }

  // ─── Selección con peso (favoritos) y variedad ───────────────

  static FoodItem _pick(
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
        final recent =
            pool.where((f) => recentlyUsed.contains(f.name)).toList();
        candidates =
            recent.isNotEmpty && recentlyUsed.length >= 2 ? recent : pool;
      case 'high':
        // Excluir lo usado recientemente
        final excluded = recentlyUsed.take(pool.length ~/ 2).toSet();
        candidates =
            pool.where((f) => !excluded.contains(f.name)).toList();
        if (candidates.isEmpty) candidates = pool;
      default: // medium
        final excluded = recentlyUsed.take(2).toSet();
        candidates =
            pool.where((f) => !excluded.contains(f.name)).toList();
        if (candidates.isEmpty) candidates = pool;
    }

    final picked = _weightedPick(candidates, favorites, rng);

    // Actualizar historial
    recentlyUsed.insert(0, picked.name);
    if (recentlyUsed.length > pool.length) {
      recentlyUsed.removeLast();
    }

    return picked;
  }

  static FoodItem _weightedPick(
    List<FoodItem> pool,
    Set<String> favorites,
    Random rng,
  ) {
    final weights =
        pool.map((f) => favorites.contains(f.name) ? 3 : 1).toList();
    final totalWeight = weights.fold(0, (s, w) => s + w);
    var pick = rng.nextInt(totalWeight);

    for (int i = 0; i < pool.length; i++) {
      pick -= weights[i];
      if (pick < 0) return pool[i];
    }
    return pool.last;
  }
}

// ─── Helper para obtener nombres de comidas según nº ─────────────

List<String> getMealSlotNames(int mealsPerDay) {
  final slots = _slotConfigs[mealsPerDay] ?? _slotConfigs[5]!;
  return slots.map((s) => s.name).toList();
}
