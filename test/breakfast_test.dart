import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/models/diet_plan.dart';
import 'package:gym_app/utils/macro_calculator.dart';
import 'package:gym_app/utils/meal_planner.dart';

import 'support/catalog_test_support.dart';

// Master's breakfast rules (#20), for breakfasts made of loose foods. They
// run without dishes (`recipes: []`), the path of a breakfast with no
// compatible dish, and on dish breakfasts that loose foods complete.

const _breakfastCereals = {
  'Avena',
  'Pan integral',
  'Tortillas',
  'Pan de centeno',
  'Tortitas de arroz',
};
const _breakfastProteins = {'Huevos', 'Pavo', 'Claras de huevo'};

FoodItem _food(MealItem item) => foodById[item.foodId]!;

List<Meal> _breakfasts(
  Set<String> allergies, {
  Set<String> disliked = const {},
}) {
  final macros = MacroCalculator.calculate(
    sex: 'male',
    weightKg: 75,
    heightCm: 178,
    age: 28,
    activityLevel: 'moderate',
    goal: 'gain',
  );
  return [
    for (var seed = 0; seed < 8; seed++)
      for (final day in MealPlanner.generate(
        MealPlanConfig(
          targetProtein: macros.protein,
          targetCarbs: macros.carbs,
          targetFat: macros.fat,
          days: 7,
          mealsPerDay: 5,
          varietyLevel: 'medium',
          favorites: {},
          allergies: allergies,
          disliked: disliked,
        ),
        random: Random(seed),
        recipes: const [],
      ))
        day.meals.first,
  ];
}

void main() {
  useTestCatalog();

  test('Gluten- and lactose-free breakfasts have one breakfast cereal', () {
    for (final breakfast in _breakfasts({'Gluten', 'Lactosa'})) {
      final foods = breakfast.items.map(_food).toList();
      final cereals = foods
          .where((f) => f.category == FoodCategory.carb)
          .toList();
      expect(
        cereals,
        hasLength(1),
        reason: breakfast.items.map((i) => i.name).join(' + '),
      );
      expect(cereals.single.name, 'Tortitas de arroz');
      for (final food in foods) {
        expect(food.allergenTags.intersection({'Gluten', 'Lactosa'}), isEmpty);
      }
    }
  });

  test('Breakfast protein is at least half a serving', () {
    for (final allergies in [
      <String>{},
      {'Gluten', 'Lactosa'},
    ]) {
      for (final breakfast in _breakfasts(allergies)) {
        for (final item in breakfast.items) {
          final food = _food(item);
          if (food.category != FoodCategory.protein) continue;
          expect(
            item.grams,
            greaterThanOrEqualTo(food.defaultServingG / 2),
            reason: item.name,
          );
          if (food.gramsPerUnit != null) {
            expect(
              item.grams,
              greaterThanOrEqualTo(food.gramsPerUnit!),
              reason: item.name,
            );
          }
        }
      }
    }
  });

  test('Breakfast cereal stays within two and a half servings', () {
    for (final breakfast in _breakfasts({})) {
      for (final item in breakfast.items) {
        final food = _food(item);
        if (food.category != FoodCategory.carb) continue;
        expect(_breakfastCereals, contains(food.name));
        expect(
          item.grams,
          lessThanOrEqualTo(food.defaultServingG * 2.5),
          reason: item.name,
        );
      }
    }
  });

  test(
    'Without any breakfast cereal, breakfast uses fruit instead of rice',
    () {
      final breakfasts = _breakfasts(
        {'Gluten'},
        disliked: {'Tortitas de arroz'},
      );
      for (final breakfast in breakfasts) {
        final foods = breakfast.items.map(_food).toList();
        expect(
          foods.where((f) => f.category == FoodCategory.carb),
          isEmpty,
          reason: breakfast.items.map((i) => i.name).join(' + '),
        );
        expect(
          foods.where((f) => f.category == FoodCategory.fruit),
          isNotEmpty,
        );
      }
    },
  );

  test('New foods are free of gluten and lactose', () {
    expect(foodByName['Tortitas de arroz']!.allergenTags, isEmpty);
    expect(foodByName['Bebida de soja']!.allergenTags, {'Soja'});
  });

  test('Loose foods that complete a dish breakfast follow the same rules', () {
    // Protein-heavy targets make the planner add loose foods to breakfasts.
    var checked = 0;
    for (final targets in [
      [150.0, 90.0, 30.0],
      [300.0, 30.0, 20.0],
      [200.0, 120.0, 40.0],
    ]) {
      for (var seed = 0; seed < 6; seed++) {
        final plan = MealPlanner.generate(
          MealPlanConfig(
            targetProtein: targets[0],
            targetCarbs: targets[1],
            targetFat: targets[2],
            days: 3,
            mealsPerDay: 4,
            varietyLevel: 'medium',
            favorites: {},
            allergies: {},
            disliked: {},
          ),
          random: Random(seed),
        );
        for (final breakfast in plan.map((d) => d.meals.first)) {
          final dishCarbs = breakfast.items
              .expand((i) => i.ingredients)
              .where((g) => g.category == FoodCategory.carb)
              .length;
          final loose = breakfast.items.where((i) => i.recipeId == null);
          final looseCereals = loose
              .where((i) => _food(i).category == FoodCategory.carb)
              .toList();
          for (final item in loose) {
            checked++;
            final food = _food(item);
            final reason = breakfast.items.map((i) => i.name).join(' + ');
            expect(
              food.category,
              isIn([
                FoodCategory.protein,
                FoodCategory.carb,
                FoodCategory.fruit,
                FoodCategory.dairy,
              ]),
              reason: reason,
            );
            if (food.category == FoodCategory.protein) {
              expect(_breakfastProteins, contains(food.name), reason: reason);
              expect(
                item.grams,
                greaterThanOrEqualTo(food.defaultServingG / 2),
                reason: reason,
              );
            }
            if (food.category == FoodCategory.carb) {
              expect(_breakfastCereals, contains(food.name), reason: reason);
              expect(
                item.grams,
                lessThanOrEqualTo(food.defaultServingG * 2.5),
                reason: reason,
              );
            }
          }
          // Never two cereals: a loose one only next to a dish without any.
          if (breakfast.items.any((i) => i.recipeId != null)) {
            expect(
              looseCereals.length,
              lessThanOrEqualTo(dishCarbs == 0 ? 1 : 0),
            );
          } else {
            expect(looseCereals.length, lessThanOrEqualTo(1));
          }
        }
      }
    }
    expect(checked, greaterThan(0));
  });
}
