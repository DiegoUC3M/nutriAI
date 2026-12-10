import '../models/food.dart';
import 'catalog_repository.dart';

export '../models/food.dart';

/// Read-only in-memory snapshot loaded from the local SQLite database.
List<FoodItem> get foodDatabase => catalogRepository.catalog.foods;
Map<String, FoodItem> get foodById => catalogRepository.catalog.foodById;
Map<String, FoodItem> get foodByName => catalogRepository.catalog.foodByName;

/// Lista de nombres de alimentos por categoría (derivada de la BD).
List<String> foodNamesFor(FoodCategory category) => foodDatabase
    .where((f) => f.category == category)
    .map((f) => f.name)
    .toList();

/// Todas las etiquetas de alérgenos presentes en la base de datos.
List<String> get allAllergenTags {
  final tags = <String>{};
  for (final f in foodDatabase) {
    tags.addAll(f.allergenTags);
  }
  return tags.toList()..sort();
}

/// Mapa de categoría a etiqueta de la lista de compra.
String shoppingLabel(FoodCategory cat) => switch (cat) {
  FoodCategory.protein => '🥩 Proteínas',
  FoodCategory.dairy => '🥛 Lácteos',
  FoodCategory.carb => '🌾 Carbohidratos',
  FoodCategory.vegetable || FoodCategory.fruit => '🥬 Verduras y frutas',
  FoodCategory.fat => '🥑 Grasas saludables',
};

/// Macro categories (proteins, carbs, fats) that the user's allergies and
/// dislikes leave without any food. The plan can still be generated (loose
/// foods fill what dishes cannot), but it may be unbalanced, so the flow
/// asks first, as master did.
List<FoodCategory> emptyMacroCategories(
  Set<String> allergies,
  Set<String> exceptions,
  Set<String> disliked,
) {
  final pool = foodDatabase.where(
    (food) =>
        !disliked.contains(food.name) &&
        (exceptions.contains(food.name) ||
            food.allergenTags.intersection(allergies).isEmpty),
  );
  return [
    for (final category in [
      FoodCategory.protein,
      FoodCategory.carb,
      FoodCategory.fat,
    ])
      if (!pool.any((food) => food.category == category)) category,
  ];
}

/// Weight of one piece when it differs from the serving: the egg serving
/// is two eggs. Other foods sold by the unit use their serving as one piece.
const _gramsPerUnit = {'huevos': 50.0};

extension FoodPieces on FoodItem {
  double? get gramsPerUnit => _gramsPerUnit[id];
}

/// Alimentos que contienen un alérgeno concreto.
List<FoodItem> foodsWithAllergen(String tag) =>
    foodDatabase.where((f) => f.allergenTags.contains(tag)).toList();

// ─── Grupos de alimentos para UI de preferencias ─────────────

class FoodGroup {
  final String emoji;
  final String title;
  final List<String> foods;
  const FoodGroup({
    required this.emoji,
    required this.title,
    required this.foods,
  });
}

const _displayGroupMeta = <DisplayGroup, (String, String)>{
  DisplayGroup.carne: ('🥩', 'Carnes y huevos'),
  DisplayGroup.pescado: ('🐟', 'Pescados'),
  DisplayGroup.marisco: ('🦐', 'Mariscos'),
  DisplayGroup.legumbre: ('🫘', 'Legumbres'),
  DisplayGroup.cerealTuberculo: ('🌾', 'Cereales y tubérculos'),
  DisplayGroup.verdura: ('🥬', 'Verduras'),
  DisplayGroup.fruta: ('🍎', 'Frutas'),
  DisplayGroup.lacteo: ('🥛', 'Lácteos'),
  DisplayGroup.frutoSeco: ('🥜', 'Frutos secos'),
  DisplayGroup.semilla: ('🌱', 'Semillas'),
};

/// Mapeo de etiqueta de alérgeno a grupos que se bloquean completamente.
const allergenBlockedGroups = <String, Set<DisplayGroup>>{
  'Pescado': {DisplayGroup.pescado},
  'Mariscos': {DisplayGroup.marisco},
  'Lactosa': {DisplayGroup.lacteo},
  'Frutos secos': {DisplayGroup.frutoSeco},
  'Frutas': {DisplayGroup.fruta},
  'Semillas': {DisplayGroup.semilla},
};

List<FoodGroup> get displayFoodGroups => DisplayGroup.values.map((g) {
  final (emoji, title) = _displayGroupMeta[g]!;
  return FoodGroup(
    emoji: emoji,
    title: title,
    foods: foodDatabase
        .where((f) => f.displayGroup == g)
        .map((f) => f.name)
        .toList(),
  );
}).toList();

/// Devuelve los grupos filtrados: excluye alimentos cuyo allergenTag
/// coincide con una alergia activa, salvo que estén en [exceptions]./// Los grupos que quedan vacíos tras el filtro se omiten.
List<FoodGroup> filteredFoodGroups(
  Set<String> allergies, [
  Set<String> exceptions = const {},
]) {
  if (allergies.isEmpty) return displayFoodGroups;

  final result = <FoodGroup>[];
  for (final g in DisplayGroup.values) {
    final foods = foodDatabase
        .where((f) => f.displayGroup == g)
        .where((f) {
          if (exceptions.contains(f.name)) return true;
          return f.allergenTags.intersection(allergies).isEmpty;
        })
        .map((f) => f.name)
        .toList();
    if (foods.isEmpty) continue;
    final (emoji, title) = _displayGroupMeta[g]!;
    result.add(FoodGroup(emoji: emoji, title: title, foods: foods));
  }
  return result;
}
