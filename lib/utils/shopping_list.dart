import 'dart:ui' show Locale;

import 'package:intl/intl.dart';

import '../data/food_database.dart';
import '../models/diet_plan.dart';

class ShoppingListItem {
  final String id;
  final String name;
  final String category;
  final double grams;

  const ShoppingListItem(this.id, this.name, this.category, this.grams);
}

/// Aggregate the actual saved ingredients, independent of recipe titles.
Map<String, List<ShoppingListItem>> buildShoppingList(List<DietDay> days) {
  final totals = <String, ShoppingListItem>{};
  for (final day in days) {
    for (final meal in day.meals) {
      for (final item in meal.items) {
        for (final ingredient in _shoppingItemsFor(item)) {
          final previous = totals[ingredient.id];
          totals[ingredient.id] = previous == null
              ? ingredient
              : ShoppingListItem(
                  ingredient.id,
                  ingredient.name,
                  ingredient.category,
                  previous.grams + ingredient.grams,
                );
        }
      }
    }
  }

  const categories = [
    '🥩 Proteínas',
    '🥛 Lácteos',
    '🌾 Carbohidratos',
    '🥬 Verduras y frutas',
    '🥑 Grasas saludables',
    '🧴 Suplementos y otros',
  ];
  return {
    for (final category in categories)
      if (totals.values.any((i) => i.category == category))
        category: totals.values.where((i) => i.category == category).toList()
          ..sort((a, b) => a.name.compareTo(b.name)),
  };
}

Iterable<({int dayIndex, String mealName, MealItem item, double grams})>
shoppingItemUses(List<DietDay> days, String id) sync* {
  for (var index = 0; index < days.length; index++) {
    for (final meal in days[index].meals) {
      for (final item in meal.items) {
        double? grams;
        for (final ingredient in _shoppingItemsFor(item)) {
          if (ingredient.id == id) {
            grams = (grams ?? 0) + ingredient.grams;
          }
        }
        if (grams != null) {
          yield (
            dayIndex: index,
            mealName: meal.name,
            item: item,
            grams: grams,
          );
        }
      }
    }
  }
}

Iterable<ShoppingListItem> _shoppingItemsFor(MealItem item) sync* {
  if (item.ingredients.isNotEmpty) {
    for (final ingredient in item.ingredients) {
      yield ShoppingListItem(
        ingredient.foodId,
        ingredient.name,
        shoppingLabel(ingredient.category),
        ingredient.grams,
      );
    }
    return;
  }

  // A loose food carries its id; plans of the old single-food
  // generator only the name. Unknown legacy combinations stay as
  // saved: do not invent a split.
  final loose = item.foodId == null ? null : foodById[item.foodId];
  final name = loose?.name ?? _legacyFoodName(item.name);
  final food = loose ?? foodByName[name];
  final grams = item.grams > 0
      ? item.grams
      : double.tryParse(
              RegExp(r'\(([\d.]+)g\)').firstMatch(item.name)?.group(1) ?? '',
            ) ??
            0;
  yield ShoppingListItem(
    food?.id ?? 'legacy:$name',
    name,
    food == null ? '🧴 Suplementos y otros' : shoppingLabel(food.category),
    grams,
  );
}

String _legacyFoodName(String name) {
  var clean = name.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
  const methods = [
    'a la plancha',
    'al horno',
    'a la parrilla',
    'al vapor',
    'salteado/a',
    'salteado',
    'salteada',
    'salteadas',
    'salteados',
    'cocido',
    'cocida',
    'cocidos',
    'cocidas',
    'hervido',
    'hervida',
    'hervidos',
    'hervidas',
    'frito',
    'frita',
    'fritos',
    'fritas',
    'asado',
    'asada',
    'asados',
    'asadas',
  ];
  for (final method in methods) {
    clean = clean.replaceFirst(
      RegExp('\\s+${RegExp.escape(method)}\$', caseSensitive: false),
      '',
    );
  }
  return clean.trim();
}

/// Quantity as the user buys it: foods sold by the unit ('ud') in whole
/// pieces, liquids in ml/L and the rest in g/kg.
String formatShoppingQuantity(ShoppingListItem item, Locale locale) {
  final food = foodById[item.id];
  if (food?.defaultUnit == 'ud' && item.grams > 0) {
    final gramsPerUnit = food!.gramsPerUnit ?? food.defaultServingG;
    final count = (item.grams / gramsPerUnit).ceil();
    if (locale.languageCode == 'en') {
      return '$count ${count == 1 ? 'unit' : 'units'}';
    }
    return '$count ${count == 1 ? 'unidad' : 'unidades'}';
  }
  if (food?.defaultUnit == 'ml') {
    if (item.grams >= 1000) {
      return '${(item.grams / 1000).toStringAsFixed(1)} L';
    }
    return '${item.grams.round()} ml';
  }
  if (item.grams >= 1000) return '${(item.grams / 1000).toStringAsFixed(1)} kg';
  return '${item.grams.round()} g';
}

String formatShoppingUseQuantity(String id, double grams, Locale locale) {
  final format = NumberFormat.decimalPattern(locale.toLanguageTag())
    ..maximumFractionDigits = 1;
  final unit = foodById[id]?.defaultUnit == 'ml' ? 'ml' : 'g';
  return '${format.format(grams)} $unit';
}
