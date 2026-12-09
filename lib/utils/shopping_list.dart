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
