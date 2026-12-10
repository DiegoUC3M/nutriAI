import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/data/recipe_database.dart';
import 'package:gym_app/models/diet_plan.dart';
import 'package:gym_app/models/recipe.dart';
import 'package:gym_app/utils/meal_planner.dart';
import 'package:gym_app/utils/shopping_list.dart';

import 'support/catalog_test_support.dart';

MealPlanConfig config({
  int days = 7,
  int meals = 5,
  String variety = 'medium',
  Set<String> allergies = const {},
  Set<String> exceptions = const {},
  Set<String> disliked = const {},
}) => MealPlanConfig(
  targetProtein: 150,
  targetCarbs: 250,
  targetFat: 70,
  days: days,
  mealsPerDay: meals,
  varietyLevel: variety,
  favorites: const {'Pollo', 'Arroz'},
  allergies: allergies,
  allergyExceptions: exceptions,
  disliked: disliked,
);

Iterable<MealItem> dishes(List<DietDay> plan) =>
    plan.expand((d) => d.meals).expand((m) => m.items);

void main() {
  useTestCatalog();
  test('bundled catalog has unique IDs and valid food relationships', () {
    expect(foodById.length, foodDatabase.length);
    expect(recipeById.length, recipeDatabase.length);
    for (final recipe in recipeDatabase) {
      expect(recipe.name, isNotEmpty);
      expect(recipe.nameEn, isNotEmpty);
      expect(recipe.preparation, isNotEmpty);
      expect(recipe.preparationEn, isNotEmpty);
      expect(recipe.mealTypes, isNotEmpty);
      expect(recipe.ingredients, isNotEmpty);
      expect(
        recipe.ingredients.map((i) => i.foodId).toSet().length,
        recipe.ingredients.length,
      );
      for (final ingredient in recipe.ingredients) {
        expect(
          foodById.containsKey(ingredient.foodId),
          isTrue,
          reason: '${recipe.id}: ${ingredient.foodId}',
        );
        expect(ingredient.grams, greaterThan(0));
      }
      expect(recipe.calories, greaterThan(0));
    }
  });

  for (final meals in [3, 4, 5, 6]) {
    test(
      '$meals meals use whole dishes with proportional ingredients and macros',
      () {
        final input = config(days: 3, meals: meals);
        final plan = MealPlanner.generate(input, random: Random(42));
        expect(plan, hasLength(3));
        for (final day in plan) {
          expect(day.meals, hasLength(meals));
          expect(
            day.totalCalories,
            closeTo(input.targetCalories, input.targetCalories * .1),
          );
          expect(
            day.totalProtein,
            closeTo(input.targetProtein, input.targetProtein * .2),
          );
          expect(
            day.totalCarbs,
            closeTo(input.targetCarbs, input.targetCarbs * .2),
          );
          expect(day.totalFat, closeTo(input.targetFat, input.targetFat * .2));
          final today = day.meals.expand((m) => m.items).map((i) => i.recipeId);
          expect(today.toSet(), hasLength(meals));
          for (final meal in day.meals) {
            expect(meal.items, hasLength(1));
            final dish = meal.items.single;
            final recipe = recipeById[dish.recipeId]!;
            expect(
              dish.servings,
              inInclusiveRange(recipe.minServings, recipe.maxServings),
            );
            expect(dish.ingredients, hasLength(recipe.ingredients.length));
            for (var i = 0; i < dish.ingredients.length; i++) {
              final ingredient = dish.ingredients[i];
              expect(ingredient.foodId, recipe.ingredients[i].foodId);
              expect(
                ingredient.grams,
                closeTo(recipe.ingredients[i].grams * dish.servings, .000001),
              );
              final food = foodById[ingredient.foodId]!;
              expect(
                ingredient.protein,
                closeTo(food.proteinForGrams(ingredient.grams), .000001),
              );
            }
            expect(
              dish.calories,
              dish.ingredients.fold<int>(0, (s, i) => s + i.calories),
            );
            expect(
              dish.protein,
              dish.ingredients.fold<double>(0, (s, i) => s + i.protein),
            );
            expect(
              dish.carbs,
              dish.ingredients.fold<double>(0, (s, i) => s + i.carbs),
            );
            expect(
              dish.fat,
              dish.ingredients.fold<double>(0, (s, i) => s + i.fat),
            );
          }
        }
      },
    );
  }

  test('high variety rotates dishes; low variety reuses a smaller catalog', () {
    final high = MealPlanner.generate(
      config(variety: 'high'),
      random: Random(11),
    );
    final low = MealPlanner.generate(
      config(variety: 'low'),
      random: Random(11),
    );
    final mains = dishes(
      high,
    ).where((i) => recipeById[i.recipeId]!.mealTypes.contains(MealType.main));
    expect(mains.map((i) => i.recipeId).toSet(), hasLength(14));
    expect(
      dishes(low).map((i) => i.recipeId).toSet().length,
      lessThan(dishes(high).map((i) => i.recipeId).toSet().length),
    );
  });

  test('different random seeds produce different menus', () {
    final a = dishes(
      MealPlanner.generate(config(days: 2), random: Random(1)),
    ).map((i) => i.recipeId).toList();
    final b = dishes(
      MealPlanner.generate(config(days: 2), random: Random(2)),
    ).map((i) => i.recipeId).toList();
    expect(a, isNot(equals(b)));
  });

  test(
    'all ingredients respect allergies and dislikes, including sauces and oil',
    () {
      final input = config(
        days: 3,
        allergies: {'Gluten', 'Lactosa', 'Frutos secos'},
        disliked: {'Cebolla', 'Pescado', 'Aceite de oliva'},
      );
      final pool = MealPlanner.compatibleRecipes(input);
      for (final recipe in pool) {
        for (final ingredient in recipe.ingredients) {
          expect(
            ingredient.food.allergenTags.intersection(input.allergies),
            isEmpty,
          );
          expect(input.disliked, isNot(contains(ingredient.food.name)));
        }
      }
      final plan = MealPlanner.generate(
        config(
          days: 3,
          allergies: {'Gluten', 'Lactosa', 'Frutos secos'},
          disliked: {'Cebolla'},
        ),
        random: Random(4),
      );
      for (final ingredient in dishes(plan).expand((i) => i.ingredients)) {
        expect(
          foodById[ingredient.foodId]!.allergenTags.intersection(
            input.allergies,
          ),
          isEmpty,
        );
        expect(ingredient.name, isNot('Cebolla'));
      }
    },
  );

  test(
    'allergy exceptions apply only to that food; dislikes still exclude it',
    () {
      final input = config(allergies: {'Gluten'}, exceptions: {'Pan integral'});
      final pool = MealPlanner.compatibleRecipes(input);
      expect(
        pool.any(
          (r) => r.ingredients.any((i) => i.food.name == 'Pan integral'),
        ),
        isTrue,
      );
      for (final r in pool) {
        for (final i in r.ingredients.where(
          (i) => i.food.allergenTags.contains('Gluten'),
        )) {
          expect(i.food.name, 'Pan integral');
        }
      }
      final blocked = MealPlanner.compatibleRecipes(
        config(
          allergies: {'Gluten'},
          exceptions: {'Pan integral'},
          disliked: {'Pan integral'},
        ),
      );
      expect(
        blocked.any(
          (r) => r.ingredients.any((i) => i.food.name == 'Pan integral'),
        ),
        isFalse,
      );
    },
  );

  test(
    'no compatible recipes fails explicitly, never substitutes random foods',
    () {
      final input = config(disliked: foodDatabase.map((f) => f.name).toSet());
      expect(MealPlanner.missingMealSlots(input), hasLength(5));
      expect(
        () => MealPlanner.generate(input),
        throwsA(isA<NoCompatibleRecipesException>()),
      );
      expect(
        () => MealPlanner.generate(
          config(),
          recipes: [recipeById['macarrones_bolonesa']!],
        ),
        throwsA(
          isA<NoCompatibleRecipesException>().having(
            (e) => e.mealSlots,
            'missing breakfast',
            contains('Desayuno'),
          ),
        ),
      );
    },
  );

  test(
    'bolognese produces an exact ingredient shopping list across servings',
    () {
      final recipe = recipeById['macarrones_bolonesa']!;
      final plan = [
        DietDay(
          dayNumber: 1,
          meals: [
            Meal(
              name: 'Almuerzo',
              items: [
                MealItem.fromRecipe(recipe, 1),
                MealItem.fromRecipe(recipe, 1.5),
              ],
            ),
          ],
        ),
      ];
      final shopping = buildShoppingList(
        plan,
      ).values.expand((items) => items).toList();
      expect(shopping, hasLength(6));
      expect(shopping.singleWhere((i) => i.id == 'pasta').grams, 500);
      expect(shopping.singleWhere((i) => i.id == 'ternera').grams, 300);
      expect(shopping.singleWhere((i) => i.id == 'tomate').grams, 375);
      expect(shopping.singleWhere((i) => i.id == 'aceite_de_oliva').grams, 20);
      expect(shopping.any((i) => i.name.contains('boloñesa')), isFalse);
    },
  );

  test('recipe snapshots and preferences survive JSON persistence', () {
    final input = config(
      days: 1,
      allergies: {'Gluten'},
      exceptions: {'Pan integral'},
    );
    final plan = MealPlanner.generate(input, random: Random(8));
    final encoded = jsonEncode(plan.map((d) => d.toJson()).toList());
    final restored = (jsonDecode(encoded) as List)
        .map((j) => DietDay.fromJson(j as Map<String, dynamic>))
        .toList();
    expect(jsonEncode(restored.map((d) => d.toJson()).toList()), encoded);
    expect(
      buildShoppingList(restored).values.expand((l) => l).map((i) => i.grams),
      buildShoppingList(plan).values.expand((l) => l).map((i) => i.grams),
    );
    final restoredConfig = MealPlanConfig.fromJson(
      jsonDecode(jsonEncode(input.toJson())) as Map<String, dynamic>,
    );
    expect(restoredConfig.toJson(), input.toJson());
  });

  test('legacy diets remain readable and retain single-food quantities', () {
    final day = DietDay.fromJson({
      'dayNumber': 1,
      'meals': [
        {
          'name': 'Almuerzo',
          'items': [
            {
              'name': 'Pollo a la plancha (150g)',
              'carbs': 0,
              'protein': 40.5,
              'fat': 5.4,
              'calories': 215,
              'grams': 150,
            },
          ],
        },
      ],
    });
    expect(day.meals.single.items.single.recipeId, isNull);
    expect(day.totalCalories, 215);
    final shopping = buildShoppingList([day]).values.single.single;
    expect(shopping.id, 'pollo');
    expect(shopping.grams, 150);
  });

  test('invalid or empty targets are rejected', () {
    expect(() => MealPlanner.generate(config(days: 0)), throwsArgumentError);
    expect(() => MealPlanner.generate(config(meals: 1)), throwsArgumentError);
  });

  // ─── Regenerating one day or one meal ─────────────────────────────

  List<String?> recipeIds(DietDay day) =>
      day.meals.expand((m) => m.items).map((i) => i.recipeId).toList();

  test('generateDay keeps the day number and differs from previousDay', () {
    final input = config(
      days: 3,
      meals: 4,
      allergies: {'Gluten', 'Lactosa'},
      disliked: {'Atún'},
    );
    for (var seed = 0; seed < 5; seed++) {
      final original = MealPlanner.generateDay(
        input,
        dayNumber: 2,
        random: Random(seed),
      );
      final replacement = MealPlanner.generateDay(
        input,
        dayNumber: 2,
        previousDay: original,
        random: Random(seed),
      );
      expect(replacement.dayNumber, 2);
      expect(replacement.meals.map((m) => m.name), getMealSlotNames(4));
      expect(recipeIds(replacement), isNot(equals(recipeIds(original))));
      expect(
        replacement.totalCalories,
        closeTo(input.targetCalories, input.targetCalories * .1),
      );
      for (final ingredient in replacement.meals
          .expand((m) => m.items)
          .expand((i) => i.ingredients)) {
        expect(ingredient.name, isNot('Atún'));
        expect(
          foodById[ingredient.foodId]!.allergenTags.intersection(
            input.allergies,
          ),
          isEmpty,
        );
      }
    }
  });

  test('generateDay with high variety avoids the dishes of recentDays', () {
    final input = config(days: 3, meals: 3, variety: 'high');
    final previous = MealPlanner.generateDay(
      input,
      dayNumber: 1,
      random: Random(3),
    );
    for (var seed = 0; seed < 5; seed++) {
      final next = MealPlanner.generateDay(
        input,
        dayNumber: 2,
        recentDays: [previous],
        random: Random(seed),
      );
      final lunch = next.meals.singleWhere((m) => m.name == 'Almuerzo');
      expect(
        recipeIds(previous),
        isNot(contains(lunch.items.single.recipeId)),
        reason: 'seed $seed',
      );
    }
  });

  test('generateDay fails explicitly when a slot has no compatible recipe', () {
    expect(
      () => MealPlanner.generateDay(
        config(disliked: foodDatabase.map((f) => f.name).toSet()),
        dayNumber: 1,
      ),
      throwsA(isA<NoCompatibleRecipesException>()),
    );
  });

  test('regenerateMeal swaps only the chosen meal and stays near targets', () {
    final input = config(days: 2, meals: 4, allergies: {'Gluten'});
    for (var seed = 0; seed < 5; seed++) {
      final day = MealPlanner.generateDay(
        input,
        dayNumber: 2,
        random: Random(seed),
      );
      for (var mealIndex = 0; mealIndex < day.meals.length; mealIndex++) {
        final updated = MealPlanner.regenerateMeal(
          input,
          day: day,
          mealIndex: mealIndex,
          random: Random(seed + 100),
        );
        expect(updated, isNotNull);
        expect(updated!.dayNumber, 2);
        expect(updated.meals, hasLength(day.meals.length));
        for (var i = 0; i < day.meals.length; i++) {
          expect(updated.meals[i].name, day.meals[i].name);
          if (i != mealIndex) {
            expect(identical(updated.meals[i], day.meals[i]), isTrue);
          }
        }
        final dish = updated.meals[mealIndex].items.single;
        expect(dish.recipeId, isNot(day.meals[mealIndex].items.single.recipeId));
        final recipe = recipeById[dish.recipeId]!;
        expect(
          dish.servings,
          inInclusiveRange(recipe.minServings, recipe.maxServings),
        );
        expect(
          updated.totalCalories,
          closeTo(input.targetCalories, input.targetCalories * .15),
        );
        for (final ingredient in dish.ingredients) {
          expect(
            foodById[ingredient.foodId]!.allergenTags,
            isNot(contains('Gluten')),
          );
        }
      }
    }
  });

  test('regenerateMeal replaces a meal of a plan saved before recipes', () {
    final input = config(days: 1, meals: 3);
    const legacy = DietDay(
      dayNumber: 1,
      meals: [
        Meal(name: 'Desayuno', items: [MealItem('Avena (80g)', 48, 10, 5, 300)]),
        Meal(
          name: 'Almuerzo',
          items: [
            MealItem('Pollo a la plancha (180g)', 0, 56, 6, 290, grams: 180),
          ],
        ),
        Meal(name: 'Cena', items: [MealItem('Huevos (120g)', 1, 15, 12, 170)]),
      ],
    );
    final updated = MealPlanner.regenerateMeal(
      input,
      day: legacy,
      mealIndex: 1,
      random: Random(1),
    );
    expect(updated, isNotNull);
    expect(updated!.meals[1].items.single.recipeId, isNotNull);
    expect(identical(updated.meals[0], legacy.meals[0]), isTrue);
    expect(identical(updated.meals[2], legacy.meals[2]), isTrue);
  });

  test('regenerateMeal returns null without an alternative or for a stale slot', () {
    final onlyBolognese = [recipeById['macarrones_bolonesa']!];
    final day = DietDay(
      dayNumber: 1,
      meals: [
        for (final name in getMealSlotNames(3))
          Meal(
            name: name,
            items: [MealItem.fromRecipe(onlyBolognese.single, 1)],
          ),
      ],
    );
    final input = config(days: 1, meals: 3);
    expect(
      MealPlanner.regenerateMeal(
        input,
        day: day,
        mealIndex: 1,
        recipes: onlyBolognese,
      ),
      isNull,
    );
    expect(MealPlanner.regenerateMeal(input, day: day, mealIndex: 5), isNull);
    expect(
      MealPlanner.regenerateMeal(config(meals: 4), day: day, mealIndex: 0),
      isNull,
    );
  });

  // ─── Daily fitting precision (master #6, #13), on whole recipes ─────

  MealPlanConfig day(double p, double c, double f, {int meals = 3}) =>
      MealPlanConfig(
        targetProtein: p,
        targetCarbs: c,
        targetFat: f,
        days: 1,
        mealsPerDay: meals,
        varietyLevel: 'medium',
        favorites: const {},
        allergies: const {},
        disliked: const {},
      );

  test('Daily fitting keeps a 1230 kcal plan within 3 percent', () {
    final input = day(90, 141, 34);
    expect(input.targetCalories, 1230);
    for (final meals in [3, 4, 5, 6]) {
      for (final seed in [0, 1, 2, 3, 4]) {
        final plan = MealPlanner.generate(
          day(90, 141, 34, meals: meals),
          random: Random(seed),
        ).single;
        expect(
          plan.totalCalories,
          closeTo(1230, 1230 * 0.03),
          reason: '$meals meals, seed $seed',
        );
      }
    }
  });

  test('Daily fitting lands every macro near its target, none short', () {
    for (final meals in [3, 4]) {
      for (final seed in [0, 1, 2, 3, 4]) {
        final plan = MealPlanner.generate(
          day(90, 141, 34, meals: meals),
          random: Random(seed),
        ).single;
        final reason = '$meals meals, seed $seed';
        expect(plan.totalProtein, closeTo(90, 5), reason: reason);
        expect(plan.totalCarbs, closeTo(141, 5), reason: reason);
        expect(plan.totalFat, closeTo(34, 3), reason: reason);
      }
    }
    final week = MealPlanner.generate(
      config(days: 7, meals: 5).copyWithTargets(126, 332, 79),
      random: Random(1),
    );
    for (final d in week) {
      expect(d.totalCalories, closeTo(2543, 2543 * 0.03));
      expect(d.totalProtein, closeTo(126, 5));
      expect(d.totalCarbs, closeTo(332, 10));
      expect(d.totalFat, closeTo(79, 3));
    }
  });

  test('Equal 1500 kcal targets produce different macro distributions', () {
    final moderate = day(75, 210, 40);
    final high = day(125, 160, 40);
    expect(moderate.targetCalories, 1500);
    expect(high.targetCalories, 1500);
    for (final seed in [0, 1, 2]) {
      final moderateDay = MealPlanner.generate(
        moderate,
        random: Random(seed),
      ).single;
      final highDay = MealPlanner.generate(high, random: Random(seed)).single;
      for (final (d, target) in [(moderateDay, moderate), (highDay, high)]) {
        expect(d.totalProtein, closeTo(target.targetProtein, 5));
        expect(d.totalCarbs, closeTo(target.targetCarbs, 8));
        expect(d.totalFat, closeTo(target.targetFat, 3));
      }
      expect(highDay.totalProtein - moderateDay.totalProtein, greaterThan(40));
      expect(moderateDay.totalCarbs - highDay.totalCarbs, greaterThan(40));
    }
  });

  test('Daily fitting keeps the snack near its calorie share', () {
    for (final seed in [0, 1, 2, 3, 4]) {
      final plan = MealPlanner.generate(
        day(90, 141, 34, meals: 4),
        random: Random(seed),
      ).single;
      final snack = plan.meals.singleWhere((m) => m.name == 'Merienda');
      // The slot aims for 10 % of the day.
      expect(
        snack.totalCalories / 1230,
        inInclusiveRange(0.05, 0.18),
        reason: 'seed $seed',
      );
      final mains = plan.meals.where((m) => m.name != 'Merienda');
      for (final meal in mains) {
        expect(meal.totalCalories, greaterThan(snack.totalCalories));
      }
    }
  });

  test(
    'Targets beyond the catalog get the closest possible whole-dish day',
    () {
      // 49 % of calories from protein: no recipe goes above 35 %, so whole
      // dishes cannot reach it. The plan must still be as close as the best
      // breakfast + two mains that an exhaustive search finds.
      final input = day(150, 90, 30);
      final targets = [150.0, 90.0, 30.0, 1230.0];
      final breakfasts = recipeDatabase
          .where((r) => r.mealTypes.contains(MealType.breakfast))
          .toList();
      final mains = recipeDatabase
          .where((r) => r.mealTypes.contains(MealType.main))
          .toList();
      var bestKcalError = double.infinity;
      var bestProteinError = double.infinity;
      var bestError = double.infinity;
      for (final b in breakfasts) {
        for (var i = 0; i < mains.length; i++) {
          for (var j = i + 1; j < mains.length; j++) {
            final totals = _bestFit([b, mains[i], mains[j]], targets);
            final error = _weightedError(totals, targets);
            if (error < bestError) {
              bestError = error;
              bestKcalError = (totals[3] - 1230).abs() / 1230;
              bestProteinError = (totals[0] - 150).abs();
            }
          }
        }
      }
      for (final seed in [0, 1, 2]) {
        final plan = MealPlanner.generate(input, random: Random(seed)).single;
        expect(
          (plan.totalCalories - 1230).abs() / 1230,
          lessThanOrEqualTo(bestKcalError + 0.02),
          reason: 'seed $seed',
        );
        expect(
          (plan.totalProtein - 150).abs(),
          lessThanOrEqualTo(bestProteinError + 5),
          reason: 'seed $seed',
        );
      }
    },
  );

  // ─── Master's rice cakes and soy drink (catalog v2) ───────────────

  test('rice cakes and soy drink are offered and used in plans', () {
    expect(
      recipeFoodNames,
      containsAll(['Tortitas de arroz', 'Bebida de soja']),
    );
    final glutenLactoseFree = config(
      days: 7,
      variety: 'high',
      allergies: {'Gluten', 'Lactosa'},
    );
    final compatible = MealPlanner.compatibleRecipes(
      glutenLactoseFree,
    ).map((r) => r.id);
    expect(
      compatible,
      containsAll([
        'tortitas_arroz_huevo_soja',
        'tortitas_arroz_pavo',
        'batido_soja_platano',
      ]),
    );
    final used = dishes(
      MealPlanner.generate(glutenLactoseFree, random: Random(3)),
    ).expand((i) => i.ingredients).map((i) => i.foodId).toSet();
    expect(used, containsAll(['tortitas_de_arroz', 'bebida_de_soja']));

    final soyFree = MealPlanner.compatibleRecipes(config(allergies: {'Soja'}));
    expect(
      soyFree.expand((r) => r.ingredients).map((i) => i.food.id),
      isNot(contains('bebida_de_soja')),
    );
    final disliked = MealPlanner.compatibleRecipes(
      config(disliked: {'Tortitas de arroz'}),
    );
    expect(
      disliked.expand((r) => r.ingredients).map((i) => i.food.id),
      isNot(contains('tortitas_de_arroz')),
    );
  });
}
extension on MealPlanConfig {
  MealPlanConfig copyWithTargets(double p, double c, double f) =>
      MealPlanConfig(
        targetProtein: p,
        targetCarbs: c,
        targetFat: f,
        days: days,
        mealsPerDay: mealsPerDay,
        varietyLevel: varietyLevel,
        favorites: favorites,
        allergies: allergies,
        allergyExceptions: allergyExceptions,
        disliked: disliked,
      );
}

List<double> _totals(List<Recipe> recipes, List<double> servings) {
  final totals = List.filled(4, 0.0);
  for (var i = 0; i < recipes.length; i++) {
    final r = recipes[i];
    totals[0] += r.protein * servings[i];
    totals[1] += r.carbs * servings[i];
    totals[2] += r.fat * servings[i];
    totals[3] += r.calories * servings[i];
  }
  return totals;
}

double _weightedError(List<double> totals, List<double> targets) {
  const weights = [1.0, 1.0, 1.0, 2.0];
  var error = 0.0;
  for (var k = 0; k < 4; k++) {
    error += weights[k] * pow((totals[k] - targets[k]) / targets[k], 2);
  }
  return error;
}

/// Independent reference: bounded coordinate descent on the servings.
List<double> _bestFit(List<Recipe> recipes, List<double> targets) {
  const weights = [1.0, 1.0, 1.0, 2.0];
  final servings = [for (final r in recipes) r.minServings];
  for (var sweep = 0; sweep < 60; sweep++) {
    for (var i = 0; i < recipes.length; i++) {
      final totals = _totals(recipes, servings);
      final r = recipes[i];
      final per = [r.protein, r.carbs, r.fat, r.calories];
      var slope = 0.0;
      var curvature = 0.0;
      for (var k = 0; k < 4; k++) {
        final norm = targets[k] * targets[k];
        slope += weights[k] * (totals[k] - targets[k]) * per[k] / norm;
        curvature += weights[k] * per[k] * per[k] / norm;
      }
      servings[i] = (servings[i] - slope / curvature)
          .clamp(r.minServings, r.maxServings)
          .toDouble();
    }
  }
  return _totals(recipes, servings);
}
