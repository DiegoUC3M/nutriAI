import 'support/catalog_test_support.dart';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/data/recipe_database.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/models/diet_plan.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_diet_result.dart';
import 'package:gym_app/screens/nutrition/steps/step_shopping_list.dart';
import 'package:gym_app/utils/meal_planner.dart';

Widget app(Widget child, {String language = 'es'}) => MaterialApp(
  theme: ThemeData.dark(),
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void phoneSize(WidgetTester tester, {double width = 420}) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

MealPlanConfig savedConfig({Set<String> disliked = const {}}) => MealPlanConfig(
  targetProtein: 150,
  targetCarbs: 250,
  targetFat: 70,
  days: 3,
  mealsPerDay: 5,
  varietyLevel: 'high',
  favorites: const {},
  allergies: const {'Gluten', 'Lactosa'},
  disliked: disliked,
);

void main() {
  useTestCatalog();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'full flow generates, displays and saves dishes and preferences',
    (tester) async {
      phoneSize(tester);
      List<DietDay>? captured;
      await tester.pumpWidget(
        app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      expect(find.text('¿Tienes alergias?'), findsOneWidget);
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pump();
      expect(find.text('Preparando tu menú de platos...'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(captured, hasLength(7));
      final firstDish = captured!.first.meals.first.items.single;
      expect(firstDish.recipeId, isNotNull);
      expect(find.text(firstDish.name), findsOneWidget);
      await tester.tap(find.text('Ingredientes y preparación').first);
      await tester.pumpAndSettle();
      expect(find.text(firstDish.preparation!), findsOneWidget);
      expect(find.text(firstDish.ingredients.first.name), findsWidgets);
      expect(tester.takeException(), isNull);
      final prefs = await SharedPreferences.getInstance();
      final saved =
          jsonDecode(prefs.getString('saved_diet')!) as Map<String, dynamic>;
      expect(saved['schemaVersion'], 2);
      expect(saved['config']['days'], 7);
      expect(
        saved['days'][0]['meals'][0]['items'][0]['ingredients'],
        isNotEmpty,
      );
    },
  );

  testWidgets('loaded plan retains allergy filters when regenerated', (
    tester,
  ) async {
    phoneSize(tester);
    final config = savedConfig();
    final initial = MealPlanner.generate(config, random: Random(1));
    SharedPreferences.setMockInitialValues({
      'saved_diet': jsonEncode({
        'schemaVersion': 2,
        'config': config.toJson(),
        'days': initial.map((d) => d.toJson()).toList(),
      }),
    });
    List<DietDay>? captured;
    await tester.pumpWidget(
      app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Regenerar'), findsOneWidget);
    await tester.tap(find.text('Regenerar'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(captured, hasLength(3));
    for (final ingredient
        in captured!
            .expand((d) => d.meals)
            .expand((m) => m.items)
            .expand((i) => i.ingredients)) {
      expect(
        foodById[ingredient.foodId]!.allergenTags.intersection(
          config.allergies,
        ),
        isEmpty,
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final stored =
        jsonDecode(prefs.getString('saved_diet')!) as Map<String, dynamic>;
    expect(
      stored['config']['allergies'],
      unorderedEquals(['Gluten', 'Lactosa']),
    );
  });

  testWidgets(
    'legacy plan opens and requests preferences before regeneration',
    (tester) async {
      phoneSize(tester);
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode([
          {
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
          },
        ]),
      });
      List<DietDay>? captured;
      await tester.pumpWidget(
        app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pollo a la plancha (150g)'), findsOneWidget);
      await tester.tap(find.text('Regenerar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Tienes alergias?'), findsOneWidget);
      expect(captured, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable recipes show actionable error without a partial plan',
    (tester) async {
      phoneSize(tester);
      final blocked = savedConfig(
        disliked: foodDatabase.map((f) => f.name).toSet(),
      );
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode({
          'schemaVersion': 2,
          'config': blocked.toJson(),
          'days': [
            DietDay(
              dayNumber: 1,
              meals: [
                Meal(
                  name: 'Almuerzo',
                  items: [
                    MealItem.fromRecipe(recipeById['macarrones_bolonesa']!, 1),
                  ],
                ),
              ],
            ).toJson(),
          ],
        }),
      });
      await tester.pumpWidget(app(const NutritionFlowScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preferencias'));
      await tester.pumpAndSettle();
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      expect(find.text('Faltan platos compatibles'), findsOneWidget);
      expect(
        find.textContaining('Desayuno, Media mañana, Almuerzo, Merienda, Cena'),
        findsOneWidget,
      );
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Configura tu plan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['es', 'en']) {
    testWidgets(
      '$language: recipe details and ingredient shopping list fit a small phone',
      (tester) async {
        phoneSize(tester, width: 360);
        final recipe = recipeById['macarrones_bolonesa']!;
        final plan = [
          DietDay(
            dayNumber: 1,
            meals: [
              Meal(name: 'Almuerzo', items: [MealItem.fromRecipe(recipe, 1)]),
            ],
          ),
        ];
        await tester.pumpWidget(
          app(
            StepDietResult(
              dietDays: plan,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: () {},
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );
        expect(
          find.text(language == 'es' ? recipe.name : recipe.nameEn),
          findsOneWidget,
        );
        await tester.tap(
          find.text(
            language == 'es'
                ? 'Ingredientes y preparación'
                : 'Ingredients and preparation',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(language == 'es' ? 'Ternera' : 'Beef'),
          findsOneWidget,
        );
        expect(find.text('120 g'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(
          app(StepShoppingList(dietDays: plan), language: language),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(language == 'es' ? 'Ternera' : 'Beef'),
          findsOneWidget,
        );
        expect(find.text('120 g'), findsOneWidget);
        expect(find.text(recipe.name), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'day selection resets when a shorter plan replaces the current one',
    (tester) async {
      phoneSize(tester);
      final plan = List.generate(
        3,
        (i) => DietDay(
          dayNumber: i + 1,
          meals: [
            Meal(
              name: 'Almuerzo',
              items: [
                MealItem.fromRecipe(recipeById['macarrones_bolonesa']!, 1),
              ],
            ),
          ],
        ),
      );
      Widget result(List<DietDay> days) => app(
        StepDietResult(
          dietDays: days,
          isGenerating: false,
          onRegenerate: () {},
          onNewDiet: () {},
          onGoToShoppingList: () {},
        ),
      );
      await tester.pumpWidget(result(plan));
      await tester.tap(find.text('Día 3'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(result([plan.first]));
      expect(tester.takeException(), isNull);
      expect(find.text('Día 1'), findsOneWidget);
    },
  );
}
