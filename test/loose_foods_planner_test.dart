import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/data/recipe_database.dart';
import 'package:gym_app/models/diet_plan.dart';
import 'package:gym_app/utils/meal_planner.dart';

import 'support/catalog_test_support.dart';

// Master's planner tests (#6, #13, #18), for the loose foods that complete
// or replace dishes. Item names keep master's format: "Pavo (150g)".

MealPlanConfig _config(
  double protein,
  double carbs,
  double fat, {
  Set<String> disliked = const {},
  Set<String> favorites = const {},
  int mealsPerDay = 3,
  int days = 1,
}) => MealPlanConfig(
  targetProtein: protein,
  targetCarbs: carbs,
  targetFat: fat,
  days: days,
  mealsPerDay: mealsPerDay,
  varietyLevel: 'medium',
  favorites: favorites,
  allergies: {},
  disliked: disliked,
);

Set<String> _allBut(Set<String> allowed) =>
    foodDatabase.map((food) => food.name).toSet().difference(allowed);

/// Every food a meal item puts on the plate: the dish ingredients or the
/// loose food itself.
Iterable<FoodItem> _foods(MealItem item) => item.recipeId == null
    ? [foodById[item.foodId]!]
    : item.ingredients.map((i) => foodById[i.foodId]!);

void main() {
  useTestCatalog();

  test('Fitted dinner nutrients match the rounded portion', () {
    final egg = foodByName['Huevos']!;
    final config = MealPlanConfig(
      targetProtein: 150,
      targetCarbs: 225,
      targetFat: 0,
      days: 1,
      mealsPerDay: 3,
      varietyLevel: 'low',
      favorites: {},
      allergies: {},
      disliked: _allBut({egg.name}),
    );

    final dinner = MealPlanner.generate(config).single.meals.last.items.single;
    expect(dinner.foodId, egg.id);
    expect(dinner.grams % 5, 0);
    expect(dinner.carbs, closeTo(egg.carbsForGrams(dinner.grams), 0.0001));
    expect(dinner.protein, closeTo(egg.proteinForGrams(dinner.grams), 0.0001));
    expect(dinner.fat, closeTo(egg.fatForGrams(dinner.grams), 0.0001));
    expect(dinner.calories, egg.caloriesForGrams(dinner.grams));
  });

  test('Equal 1500 kcal targets produce different macro distributions', () {
    final disliked = _allBut({'Pavo', 'Arroz', 'Aceite de oliva'});
    final moderate = _config(150, 135, 40, disliked: disliked);
    final high = _config(300, 30, 20, disliked: disliked);
    expect(moderate.targetCalories, 1500);
    expect(high.targetCalories, 1500);

    final moderateDay = MealPlanner.generate(moderate).single;
    final highDay = MealPlanner.generate(high).single;
    for (final (day, target) in [(moderateDay, moderate), (highDay, high)]) {
      expect(day.totalProtein, closeTo(target.targetProtein, 10));
      expect(day.totalCarbs, closeTo(target.targetCarbs, 10));
      expect(day.totalFat, closeTo(target.targetFat, 5));
    }
    expect(highDay.totalProtein - moderateDay.totalProtein, greaterThan(120));
    expect(moderateDay.totalCarbs - highDay.totalCarbs, greaterThan(85));
  });

  test('Daily fitting corrects fat overshoot without a macro deficit', () {
    for (var seed = 40; seed < 50; seed++) {
      final day = MealPlanner.generate(
        _config(150, 90, 30),
        random: Random(seed),
      ).single;
      expect(day.totalFat, closeTo(30, 5), reason: 'seed $seed');
      expect(day.totalProtein, closeTo(150, 5), reason: 'seed $seed');
      expect(day.totalCarbs, closeTo(90, 5), reason: 'seed $seed');
    }
  });

  test('Daily fitting keeps the snack near its calorie share', () {
    for (var seed = 0; seed < 10; seed++) {
      final day = MealPlanner.generate(
        _config(150, 90, 30, mealsPerDay: 4),
        random: Random(seed),
      ).single;
      final snack = day.meals.singleWhere((meal) => meal.name == 'Merienda');
      expect(snack.totalCalories, inInclusiveRange(78, 168), reason: '$seed');
    }
  });

  test('Supplemental snack foods are suitable and snack-sized', () {
    for (var seed = 0; seed < 5; seed++) {
      final day = MealPlanner.generate(
        _config(300, 30, 20, mealsPerDay: 4),
        random: Random(seed),
      ).single;
      final snack = day.meals.singleWhere((meal) => meal.name == 'Merienda');
      expect(snack.items, isNotEmpty);
      for (final item in snack.items.where((i) => i.recipeId == null)) {
        final food = foodById[item.foodId]!;
        expect(
          food.category,
          isIn([FoodCategory.fruit, FoodCategory.dairy, FoodCategory.fat]),
          reason: item.name,
        );
        expect(item.grams, lessThanOrEqualTo(food.defaultServingG));
      }
    }
  });

  test('A loose snack gets a second food when one serving is not enough', () {
    // No snack dish is left, and one serving of fruit (say 100 g of figs,
    // 74 kcal) is far below a 2500 kcal day's snack: another kind of snack
    // food joins it instead of a tiny snack or an oversized portion.
    const noSnackDish = {
      'Almendras',
      'Mantequilla de cacahuete',
      'Naranja',
      'Plátano',
      'Queso cottage',
      'Tahini',
      'Tomate',
    };
    for (var seed = 0; seed < 20; seed++) {
      final day = MealPlanner.generate(
        _config(150, 300, 80, mealsPerDay: 5, disliked: noSnackDish),
        random: Random(seed),
      ).single;
      for (final meal in day.meals) {
        if (meal.name != 'Media mañana' && meal.name != 'Merienda') continue;
        final names = meal.items.map((i) => i.name).join(' + ');
        expect(meal.items.every((i) => i.recipeId == null), isTrue);
        expect(
          meal.totalCalories / day.totalCalories,
          inInclusiveRange(0.06, 0.14),
          reason: 'seed $seed: $names',
        );
        for (final item in meal.items) {
          final food = foodById[item.foodId]!;
          expect(noSnackDish, isNot(contains(food.name)));
          expect(item.grams, lessThanOrEqualTo(food.defaultServingG));
        }
      }
    }
  });

  test(
    'Oil-only snacks do not force the six-meal plan over its fat target',
    () {
      final day = MealPlanner.generate(
        _config(
          150,
          150,
          30,
          mealsPerDay: 6,
          disliked: _allBut({'Pavo', 'Arroz', 'Aceite de oliva'}),
        ),
        random: Random(0),
      ).single;
      expect(day.totalFat, closeTo(30, 5));
    },
  );

  test('Six meals land every macro of the 1230 kcal plan within 3 g', () {
    for (var seed = 0; seed < 10; seed++) {
      final day = MealPlanner.generate(
        _config(150, 90, 30, mealsPerDay: 6),
        random: Random(seed),
      ).single;
      expect(day.totalProtein, closeTo(150, 3), reason: 'seed $seed');
      expect(day.totalCarbs, closeTo(90, 3), reason: 'seed $seed');
      expect(day.totalFat, closeTo(30, 3), reason: 'seed $seed');
    }
  });

  test('MealPlanner.generate produces valid diet', () {
    final config = MealPlanConfig(
      targetProtein: 150.0,
      targetCarbs: 250.0,
      targetFat: 70.0,
      days: 7,
      mealsPerDay: 5,
      varietyLevel: 'medium',
      favorites: <String>{},
      allergies: <String>{},
      disliked: <String>{},
    );

    final result = MealPlanner.generate(config);
    expect(result.length, 7);
    for (final day in result) {
      expect(day.meals.length, 5);
    }
  });

  test('MealPlanner.generate with favorites', () {
    final config = MealPlanConfig(
      targetProtein: 120.0,
      targetCarbs: 200.0,
      targetFat: 60.0,
      days: 3,
      mealsPerDay: 3,
      varietyLevel: 'low',
      favorites: {'Pollo', 'Arroz', 'Brócoli'},
      allergies: {'Gluten'},
      disliked: {'Tofu'},
    );

    final result = MealPlanner.generate(config);
    expect(result.length, 3);
    for (final day in result) {
      expect(day.meals.length, 3);
      for (final item in day.meals.expand((m) => m.items)) {
        for (final food in _foods(item)) {
          expect(food.name, isNot('Tofu'));
          expect(food.allergenTags, isNot(contains('Gluten')));
        }
      }
    }
  });

  test('Favorites without a dish appear as loose foods; dislikes never', () {
    final withoutDish = foodDatabase
        .where((f) => !recipeFoodNames.contains(f.name))
        .map((f) => f.name)
        .toSet();
    expect(withoutDish, containsAll(['Mango', 'Pistachos', 'Cordero']));
    final config = _config(
      150,
      250,
      70,
      mealsPerDay: 5,
      days: 7,
      favorites: {'Mango', 'Pistachos', 'Cordero'},
      disliked: {'Pollo', 'Arroz', 'Huevos'},
    );
    for (var seed = 0; seed < 3; seed++) {
      final plan = MealPlanner.generate(config, random: Random(seed));
      final eaten = <String>{};
      for (final day in plan) {
        for (final item in day.meals.expand((m) => m.items)) {
          for (final food in _foods(item)) {
            eaten.add(food.name);
            expect(config.disliked, isNot(contains(food.name)));
          }
        }
        final favorites = day.meals
            .expand((m) => m.items)
            .where((i) => i.recipeId == null)
            .map((i) => foodById[i.foodId]!)
            .where((f) => config.favorites.contains(f.name));
        expect(
          favorites,
          isNotEmpty,
          reason: 'seed $seed day ${day.dayNumber}',
        );
        for (final item in day.meals.expand((m) => m.items)) {
          final food = foodById[item.foodId];
          if (food != null && config.favorites.contains(food.name)) {
            expect(item.grams, greaterThanOrEqualTo(food.defaultServingG / 2));
          }
        }
      }
      expect(eaten, containsAll(config.favorites), reason: 'seed $seed');
    }
  });

  test(
    'MealPlanner.generateDay preserves dayNumber, respects exclusions, and varies from previousDay',
    () {
      final config = MealPlanConfig(
        targetProtein: 140.0,
        targetCarbs: 180.0,
        targetFat: 50.0,
        days: 3,
        mealsPerDay: 4,
        varietyLevel: 'medium',
        favorites: {'Pollo'},
        allergies: {'Gluten', 'Lactosa'},
        disliked: {'Atún'},
      );

      final original = MealPlanner.generateDay(
        config,
        dayNumber: 2,
        random: Random(7),
      );
      final replacement = MealPlanner.generateDay(
        config,
        dayNumber: 2,
        previousDay: original,
        random: Random(7),
      );

      expect(replacement.dayNumber, 2);
      expect(replacement.meals.length, 4);
      expect(
        replacement.totalCalories,
        closeTo(config.targetCalories, config.targetCalories * 0.08),
      );
      final originalItems = original.meals
          .expand((m) => m.items.map((i) => i.name))
          .toList();
      final replacementItems = replacement.meals
          .expand((m) => m.items.map((i) => i.name))
          .toList();
      expect(replacementItems, isNot(equals(originalItems)));
      for (final item in replacement.meals.expand((m) => m.items)) {
        expect(_foods(item).map((f) => f.name), isNot(contains('Atún')));
      }
    },
  );

  test(
    'MealPlanner.regenerateMeal swaps only the chosen meal and stays near targets',
    () {
      final config = MealPlanConfig(
        targetProtein: 140.0,
        targetCarbs: 180.0,
        targetFat: 50.0,
        days: 2,
        mealsPerDay: 4,
        varietyLevel: 'medium',
        favorites: {},
        allergies: {'Gluten'},
        disliked: {'Atún'},
      );
      String foods(Meal meal) =>
          (meal.items.map((i) => i.recipeId ?? i.foodId!).toList()..sort())
              .join('|');

      for (var seed = 0; seed < 10; seed++) {
        final day = MealPlanner.generateDay(
          config,
          dayNumber: 2,
          random: Random(seed),
        );
        for (var mealIndex = 0; mealIndex < day.meals.length; mealIndex++) {
          final updated = MealPlanner.regenerateMeal(
            config,
            day: day,
            mealIndex: mealIndex,
            random: Random(seed + 100),
          );
          expect(updated, isNotNull);
          expect(updated!.dayNumber, 2);
          expect(updated.meals.length, day.meals.length);
          for (var i = 0; i < day.meals.length; i++) {
            expect(updated.meals[i].name, day.meals[i].name);
            if (i != mealIndex) {
              expect(identical(updated.meals[i], day.meals[i]), isTrue);
            }
          }
          expect(
            foods(updated.meals[mealIndex]),
            isNot(foods(day.meals[mealIndex])),
          );
          expect(
            updated.totalCalories,
            closeTo(config.targetCalories, config.targetCalories * 0.15),
          );
          for (final item in updated.meals[mealIndex].items) {
            for (final food in _foods(item)) {
              expect(food.name, isNot('Atún'));
              expect(food.name, isNot('Pan integral'));
            }
          }
        }
      }
    },
  );

  test(
    'MealPlanner.regenerateMeal finds allowed alternatives with low variety',
    () {
      const allowed = {
        'Pollo',
        'Pavo',
        'Arroz',
        'Patata',
        'Brócoli',
        'Espinacas',
        'Aceite de oliva',
      };
      final config = MealPlanConfig(
        targetProtein: 140,
        targetCarbs: 180,
        targetFat: 50,
        days: 3,
        mealsPerDay: 3,
        varietyLevel: 'low',
        favorites: {},
        allergies: {},
        disliked: _allBut(allowed),
      );
      const lunch = Meal(
        name: 'Almuerzo',
        items: [
          MealItem('Pollo a la plancha (180g)', 0, 56, 6, 290, grams: 180),
          MealItem('Arroz (90g)', 70, 6, 1, 320, grams: 90),
          MealItem('Brócoli al vapor (150g)', 10, 4, 1, 50, grams: 150),
          MealItem('Aceite de oliva (10g)', 0, 0, 10, 90, grams: 10),
        ],
      );
      const day = DietDay(
        dayNumber: 2,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Avena (80g)', 48, 10, 5, 300)],
          ),
          lunch,
          Meal(
            name: 'Cena',
            items: [MealItem('Huevos (120g)', 1, 15, 12, 170)],
          ),
        ],
      );
      const recent = DietDay(dayNumber: 1, meals: [lunch, lunch, lunch]);

      for (var seed = 0; seed < 10; seed++) {
        final updated = MealPlanner.regenerateMeal(
          config,
          day: day,
          mealIndex: 1,
          recentDays: [recent],
          random: Random(seed),
        );
        expect(updated, isNotNull, reason: 'seed $seed');
      }
    },
  );

  test(
    'MealPlanner.regenerateMeal returns null without an alternative or for a stale slot',
    () {
      final egg = foodByName['Huevos']!;
      final onlyEggs = MealPlanConfig(
        targetProtein: 100,
        targetCarbs: 50,
        targetFat: 40,
        days: 1,
        mealsPerDay: 3,
        varietyLevel: 'low',
        favorites: {},
        allergies: {},
        disliked: _allBut({egg.name}),
      );
      final day = MealPlanner.generateDay(
        onlyEggs,
        dayNumber: 1,
        random: Random(1),
      );
      expect(
        MealPlanner.regenerateMeal(
          onlyEggs,
          day: day,
          mealIndex: 0,
          random: Random(2),
        ),
        isNull,
      );
      expect(
        MealPlanner.regenerateMeal(onlyEggs, day: day, mealIndex: 5),
        isNull,
      );

      final fourMeals = MealPlanConfig(
        targetProtein: 100,
        targetCarbs: 50,
        targetFat: 40,
        days: 1,
        mealsPerDay: 4,
        varietyLevel: 'low',
        favorites: {},
        allergies: {},
        disliked: {},
      );
      expect(
        MealPlanner.regenerateMeal(fourMeals, day: day, mealIndex: 0),
        isNull,
      );
    },
  );

  test(
    'MealPlanner.generateDay terminates when pool has no alternative foods',
    () {
      final egg = foodByName['Huevos']!;
      final config = MealPlanConfig(
        targetProtein: 100,
        targetCarbs: 50,
        targetFat: 40,
        days: 1,
        mealsPerDay: 3,
        varietyLevel: 'low',
        favorites: {},
        allergies: {},
        disliked: _allBut({egg.name}),
      );

      final original = MealPlanner.generateDay(
        config,
        dayNumber: 1,
        random: Random(1),
      );
      final replacement = MealPlanner.generateDay(
        config,
        dayNumber: 1,
        previousDay: original,
        random: Random(1),
      );
      expect(replacement.dayNumber, 1);
      expect(replacement.meals.length, 3);
    },
  );

  test('MealPlanner.generateDay respects high variety against recentDays', () {
    final config = MealPlanConfig(
      targetProtein: 140.0,
      targetCarbs: 180.0,
      targetFat: 50.0,
      days: 3,
      mealsPerDay: 3,
      varietyLevel: 'high',
      favorites: {},
      allergies: {},
      disliked: {},
    );
    const prevDay = DietDay(
      dayNumber: 1,
      meals: [
        Meal(
          name: 'Cena',
          items: [
            MealItem('Salmón a la plancha (150g)', 0, 30, 18, 300, grams: 150),
          ],
        ),
      ],
    );

    for (var seed = 0; seed < 10; seed++) {
      // Loose-food lunches (no dishes), where master's rule applies.
      final replacement = MealPlanner.generateDay(
        config,
        dayNumber: 2,
        recentDays: const [prevDay],
        random: Random(seed),
        recipes: const [],
      );
      final lunch = replacement.meals.singleWhere((m) => m.name == 'Almuerzo');
      expect(
        lunch.items.first.name.startsWith('Salmón'),
        isFalse,
        reason: 'seed $seed repeated previous dinner protein at lunch',
      );
    }
  });
}
