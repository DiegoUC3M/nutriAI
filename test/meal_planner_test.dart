import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/utils/meal_planner.dart';

void main() {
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
      disliked: foodDatabase
          .map((food) => food.name)
          .where((name) => name != egg.name)
          .toSet(),
    );

    final dinner = MealPlanner.generate(config).single.meals.last.items.single;
    expect(dinner.grams % 5, 0);
    expect(dinner.carbs, closeTo(egg.carbsForGrams(dinner.grams), 0.0001));
    expect(dinner.protein, closeTo(egg.proteinForGrams(dinner.grams), 0.0001));
    expect(dinner.fat, closeTo(egg.fatForGrams(dinner.grams), 0.0001));
    expect(dinner.calories, egg.caloriesForGrams(dinner.grams));
  });

  test('Equal 1500 kcal targets produce different macro distributions', () {
    const allowed = {'Pavo', 'Arroz', 'Aceite de oliva'};
    final disliked = foodDatabase
        .map((food) => food.name)
        .toSet()
        .difference(allowed);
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

  test('Daily fitting keeps the 1230 kcal plan within 3 percent', () {
    final config = _config(150, 90, 30);
    expect(config.targetCalories, 1230);
    for (final seed in [0, 1, 2, 3, 4]) {
      final day = MealPlanner.generate(config, random: Random(seed)).single;
      expect(
        day.totalCalories,
        closeTo(1230, 1230 * 0.03),
        reason: 'seed $seed',
      );
    }
  });

  test('Daily fitting corrects fat overshoot without a macro deficit', () {
    final day = MealPlanner.generate(
      _config(150, 90, 30),
      random: Random(46),
    ).single;
    expect(day.totalFat, closeTo(30, 5));
    expect(day.totalProtein, closeTo(150, 5));
    expect(day.totalCarbs, closeTo(90, 5));
  });

  test('Daily fitting keeps the apple snack near its calorie share', () {
    final day = MealPlanner.generate(
      _config(150, 90, 30, mealsPerDay: 4),
      random: Random(58),
    ).single;
    final snack = day.meals.singleWhere((meal) => meal.name == 'Merienda');
    expect(snack.items.any((item) => item.name.startsWith('Manzana ')), isTrue);
    expect(snack.totalCalories, inInclusiveRange(78, 168));
  });

  test('Supplemental snack foods are suitable and snack-sized', () {
    final day = MealPlanner.generate(
      _config(300, 30, 20, mealsPerDay: 4),
      random: Random(0),
    ).single;
    final snack = day.meals.singleWhere((meal) => meal.name == 'Merienda');
    expect(snack.items, isNotEmpty);
    for (final item in snack.items) {
      final food = foodByName[item.name.split(' (').first]!;
      expect(
        food.category,
        isIn([FoodCategory.fruit, FoodCategory.dairy, FoodCategory.fat]),
        reason: item.name,
      );
      expect(item.grams, lessThanOrEqualTo(food.defaultServingG));
    }
  });

  test('Oil-only snacks do not force the six-meal plan over its fat target', () {
    final disliked = foodDatabase
        .map((food) => food.name)
        .toSet()
        .difference({'Pavo', 'Arroz', 'Aceite de oliva'});
    final day = MealPlanner.generate(
      _config(150, 150, 30, mealsPerDay: 6, disliked: disliked),
      random: Random(0),
    ).single;
    expect(day.totalFat, closeTo(30, 5));
  });

  test('A supplement can fit better in a meal with a smaller calorie gap', () {
    final day = MealPlanner.generate(
      _config(150, 90, 30, mealsPerDay: 6),
      random: Random(21),
    ).single;
    final lunch = day.meals.singleWhere((meal) => meal.name == 'Almuerzo');
    expect(lunch.items.any((item) => item.name.startsWith('Gambas ')), isTrue);
    expect(day.totalProtein, closeTo(150, 3));
    expect(day.totalCarbs, closeTo(90, 3));
    expect(day.totalFat, closeTo(30, 3));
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
    }
  });

  test('MealPlanner.generateDay preserves dayNumber, respects exclusions, and varies from previousDay', () {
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

    for (final itemName in replacementItems) {
      expect(itemName.contains('Atún'), isFalse);
    }
  });

  test('MealPlanner.regenerateMeal swaps only the chosen meal and stays near targets', () {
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
    String foods(Meal meal) => (meal.items
            .map((i) => i.name.replaceAll(RegExp(r'\s*\([^)]*\)'), ''))
            .toList()
          ..sort())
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
          expect(item.name.contains('Atún'), isFalse);
          expect(item.name.startsWith('Pan integral'), isFalse);
        }
      }
    }
  });

  test('MealPlanner.regenerateMeal finds allowed alternatives with low variety', () {
    const allowed = {
      'Pollo', 'Pavo', 'Arroz', 'Patata', 'Brócoli', 'Espinacas',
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
      disliked: foodDatabase
          .map((food) => food.name)
          .where((name) => !allowed.contains(name))
          .toSet(),
    );
    const lunch = Meal(name: 'Almuerzo', items: [
      MealItem('Pollo a la plancha (180g)', 0, 56, 6, 290, grams: 180),
      MealItem('Arroz (90g)', 70, 6, 1, 320, grams: 90),
      MealItem('Brócoli al vapor (150g)', 10, 4, 1, 50, grams: 150),
      MealItem('Aceite de oliva (10g)', 0, 0, 10, 90, grams: 10),
    ]);
    const day = DietDay(dayNumber: 2, meals: [
      Meal(name: 'Desayuno', items: [MealItem('Avena (80g)', 48, 10, 5, 300)]),
      lunch,
      Meal(name: 'Cena', items: [MealItem('Huevos (120g)', 1, 15, 12, 170)]),
    ]);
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
  });

  test('MealPlanner.regenerateMeal returns null without an alternative or for a stale slot', () {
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
      disliked: foodDatabase
          .map((food) => food.name)
          .where((name) => name != egg.name)
          .toSet(),
    );
    final day = MealPlanner.generateDay(onlyEggs, dayNumber: 1, random: Random(1));
    expect(
      MealPlanner.regenerateMeal(onlyEggs, day: day, mealIndex: 0, random: Random(2)),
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
  });

  test('MealPlanner.generateDay terminates when pool has no alternative foods', () {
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
      disliked: foodDatabase
          .map((food) => food.name)
          .where((name) => name != egg.name)
          .toSet(),
    );

    final original = MealPlanner.generateDay(config, dayNumber: 1, random: Random(1));
    final replacement = MealPlanner.generateDay(
      config,
      dayNumber: 1,
      previousDay: original,
      random: Random(1),
    );
    expect(replacement.dayNumber, 1);
    expect(replacement.meals.length, 3);
  });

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
      final replacement = MealPlanner.generateDay(
        config,
        dayNumber: 2,
        recentDays: const [prevDay],
        random: Random(seed),
      );
      final lunch = replacement.meals.singleWhere((m) => m.name == 'Almuerzo');
      expect(
        lunch.items.any((i) => i.name.startsWith('Salmón')),
        isFalse,
        reason: 'seed $seed repeated previous dinner protein at lunch',
      );
    }
  });
}

MealPlanConfig _config(
  double protein,
  double carbs,
  double fat, {
  Set<String> disliked = const {},
  int mealsPerDay = 3,
}) => MealPlanConfig(
  targetProtein: protein,
  targetCarbs: carbs,
  targetFat: fat,
  days: 1,
  mealsPerDay: mealsPerDay,
  varietyLevel: 'medium',
  favorites: {},
  allergies: {},
  disliked: disliked,
);
