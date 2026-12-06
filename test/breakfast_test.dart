import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/utils/macro_calculator.dart';
import 'package:gym_app/utils/meal_planner.dart';

const _breakfastCereals = {
  'Avena', 'Pan integral', 'Tortillas', 'Pan de centeno', 'Tortitas de arroz',
};

FoodItem _food(MealItem item) =>
    foodByName[item.name.replaceFirst(RegExp(r'\s*\(\d+g\)$'), '')]!;

List<Meal> _breakfasts(Set<String> allergies, {Set<String> disliked = const {}}) {
  final macros = MacroCalculator.calculate(
    sex: 'male', weightKg: 75, heightCm: 178, age: 28,
    activityLevel: 'moderate', goal: 'gain',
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
      ))
        day.meals.first,
  ];
}

void main() {
  test('Gluten- and lactose-free breakfasts have one breakfast cereal', () {
    for (final breakfast in _breakfasts({'Gluten', 'Lactosa'})) {
      final foods = breakfast.items.map(_food).toList();
      final cereals = foods.where((f) => f.category == FoodCategory.carb).toList();
      expect(cereals, hasLength(1), reason: breakfast.items.map((i) => i.name).join(' + '));
      expect(cereals.single.name, 'Tortitas de arroz');
      for (final food in foods) {
        expect(food.allergenTags.intersection({'Gluten', 'Lactosa'}), isEmpty);
      }
    }
  });

  test('Breakfast protein is at least half a serving', () {
    for (final allergies in [<String>{}, {'Gluten', 'Lactosa'}]) {
      for (final breakfast in _breakfasts(allergies)) {
        for (final item in breakfast.items) {
          final food = _food(item);
          if (food.category != FoodCategory.protein) continue;
          expect(item.grams, greaterThanOrEqualTo(food.defaultServingG / 2),
              reason: item.name);
          if (food.gramsPerUnit != null) {
            expect(item.grams, greaterThanOrEqualTo(food.gramsPerUnit!), reason: item.name);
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
        expect(item.grams, lessThanOrEqualTo(food.defaultServingG * 2.5), reason: item.name);
      }
    }
  });

  test('Without any breakfast cereal, breakfast uses fruit instead of rice', () {
    final breakfasts = _breakfasts({'Gluten'}, disliked: {'Tortitas de arroz'});
    for (final breakfast in breakfasts) {
      final foods = breakfast.items.map(_food).toList();
      expect(foods.where((f) => f.category == FoodCategory.carb), isEmpty,
          reason: breakfast.items.map((i) => i.name).join(' + '));
      expect(foods.where((f) => f.category == FoodCategory.fruit), isNotEmpty);
    }
  });

  test('New foods are free of gluten and lactose', () {
    expect(foodByName['Tortitas de arroz']!.allergenTags, isEmpty);
    expect(foodByName['Bebida de soja']!.allergenTags, {'Soja'});
  });
}
