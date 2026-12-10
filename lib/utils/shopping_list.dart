import 'dart:ui' show Locale;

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
  void add(String id, String name, String category, double grams) {
    final previous = totals[id];
    totals[id] = ShoppingListItem(
      id,
      name,
      category,
      (previous?.grams ?? 0) + grams,
    );
  }

  for (final day in days) {
    for (final meal in day.meals) {
      for (final item in meal.items) {
        if (item.ingredients.isNotEmpty) {
          for (final ingredient in item.ingredients) {
            add(
              ingredient.foodId,
              ingredient.name,
              shoppingLabel(ingredient.category),
              ingredient.grams,
            );
          }
        } else {
          // Read-only compatibility with the old single-food generator.
          // Unknown legacy combinations stay as saved: do not invent a split.
          final name = _legacyFoodName(item.name);
          final food = foodByName[name];
          final grams = item.grams > 0
              ? item.grams
              : double.tryParse(
                      RegExp(
                            r'\(([\d.]+)g\)',
                          ).firstMatch(item.name)?.group(1) ??
                          '',
                    ) ??
                    0;
          add(
            food?.id ?? 'legacy:$name',
            name,
            food == null
                ? '🧴 Suplementos y otros'
                : shoppingLabel(food.category),
            grams,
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

/// Weight of one piece when it differs from the catalog serving: the egg
/// serving is two eggs. Other foods sold by the unit (fruit, yogurts) use
/// their serving size as one piece, as master did.
const _gramsPerUnit = {'huevos': 50.0};

/// Quantity as the user buys it: foods sold by the unit ('ud') in whole
/// pieces, liquids in ml/L and the rest in g/kg.
String formatShoppingQuantity(ShoppingListItem item, Locale locale) {
  final food = foodById[item.id];
  if (food?.defaultUnit == 'ud' && item.grams > 0) {
    final gramsPerUnit = _gramsPerUnit[item.id] ?? food!.defaultServingG;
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
