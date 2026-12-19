import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/food_database.dart';
import 'package:gym_app/data/recipe_database.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/l10n/translations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_allergies.dart';
import 'package:gym_app/screens/nutrition/steps/step_days_selection.dart';
import 'package:gym_app/screens/nutrition/steps/step_diet_result.dart';
import 'package:gym_app/screens/nutrition/steps/step_disliked.dart';
import 'package:gym_app/screens/nutrition/steps/step_favorites.dart';
import 'package:gym_app/screens/nutrition/steps/step_macros_config.dart';
import 'package:gym_app/screens/nutrition/steps/step_plan_config.dart';
import 'package:gym_app/screens/nutrition/steps/step_shopping_list.dart';
import 'package:gym_app/utils/meal_planner.dart';
import 'package:gym_app/widgets/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (language, removeLabel, addLabel, presetLabel) in [
    ('en', 'Remove one day', 'Add one day', '14 days'),
    ('es', 'Quitar un día', 'Añadir un día', '14 días'),
  ]) {
    testWidgets('adjusts plan duration one day at a time ($language)', (
      tester,
    ) async {
      _phoneSize(tester, width: 320);
      var days = 1;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => StepDaysSelection(
              days: days,
              onDaysChanged: (value) => setState(() => days = value),
            ),
          ),
          language: language,
        ),
      );

      final remove = find.widgetWithIcon(IconButton, Icons.remove);
      final add = find.widgetWithIcon(IconButton, Icons.add);
      final slider = find.byType(Slider);

      expect(tester.widget<IconButton>(remove).tooltip, removeLabel);
      expect(tester.widget<IconButton>(add).tooltip, addLabel);
      expect(tester.widget<IconButton>(remove).onPressed, isNull);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(days, 2);
      expect(tester.widget<Slider>(slider).value, 2);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(days, 1);
      expect(tester.widget<IconButton>(remove).onPressed, isNull);

      await tester.tap(find.text(presetLabel));
      await tester.pumpAndSettle();
      expect(days, 14);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(days, 15);
      expect(find.text('15'), findsOneWidget);

      await tester.tapAt(
        tester
            .getCenter(slider)
            .translate(tester.getSize(slider).width / 2 - 2, 0),
      );
      await tester.pumpAndSettle();
      expect(days, 30);
      expect(tester.widget<IconButton>(add).onPressed, isNull);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(days, 29);
      expect(tester.widget<IconButton>(add).onPressed, isNotNull);
    });
  }

  group('Meal completion tracking', () {
    const days = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Avena', 50, 20, 10, 400)],
          ),
          Meal(
            name: 'Almuerzo',
            items: [MealItem('Pollo', 60, 45, 15, 600)],
          ),
        ],
      ),
      DietDay(
        dayNumber: 2,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Huevos', 10, 30, 20, 340)],
          ),
        ],
      ),
    ];

    Future<void> openPlan(WidgetTester tester) async {
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: days,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();
    }

    final jump = find.text('Next pending meal');
    final mark = find.byTooltip('Mark meal as eaten');

    testWidgets('jumps to a pending meal below the current viewport', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(480, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({
        StepDietResult.completedMealsPrefsKey: jsonEncode({
          'diet': dietPlanSignature(days),
          'completed': [StepDietResult.mealCompletionKey(0, 0)],
        }),
      });
      await openPlan(tester);

      final lunch = find.text('Lunch').hitTestable();
      expect(lunch, findsNothing);
      await tester.tap(jump);
      await tester.pumpAndSettle();

      expect(lunch, findsOneWidget);
      expect(mark.hitTestable(), findsOneWidget);
      expect(find.text('Chicken'), findsOneWidget);
      expect(find.byTooltip('Unmark meal as eaten'), findsOneWidget);
    });

    testWidgets('jumps forward when all meals on the current day are eaten', (
      tester,
    ) async {
      _phoneSize(tester);
      await openPlan(tester);
      expect(jump, findsNothing);

      for (var index = 0; index < days.first.meals.length; index++) {
        await tester.tap(mark.first);
        await tester.pumpAndSettle();
      }
      await tester.tap(jump);
      await tester.pumpAndSettle();

      expect(find.text('Eggs').hitTestable(), findsOneWidget);
      expect(mark.hitTestable(), findsOneWidget);
    });

    testWidgets('jumps back to the first day with no meals completed', (
      tester,
    ) async {
      await openPlan(tester);
      await tester.tap(find.text('Day 2'));
      await tester.pumpAndSettle();

      expect(find.text('Eggs').hitTestable(), findsOneWidget);
      await tester.tap(jump);
      await tester.pumpAndSettle();

      expect(find.text('Oats').hitTestable(), findsOneWidget);
      expect(jump, findsNothing);
    });

    testWidgets('hides the jump after all meals are completed', (tester) async {
      _phoneSize(tester);
      await openPlan(tester);
      for (var index = 0; index < days.first.meals.length; index++) {
        await tester.tap(mark.first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Day 2'));
      await tester.pumpAndSettle();
      expect(jump, findsOneWidget);

      await tester.tap(mark);
      await tester.pumpAndSettle();

      expect(jump, findsNothing);
      expect(find.text('1 / 1 meals completed'), findsOneWidget);
      await tester.tap(find.text('Day 1'));
      await tester.pumpAndSettle();
      expect(jump, findsNothing);
    });

    for (final (language, markTooltip, unmarkTooltip, progress1, kcal1, progress2, kcal2) in [
      (
        'en',
        'Mark meal as eaten',
        'Unmark meal as eaten',
        '1 / 2 meals completed',
        '400 / 1000 kcal eaten',
        '2 / 2 meals completed',
        '1000 / 1000 kcal eaten',
      ),
      (
        'es',
        'Marcar comida como hecha',
        'Desmarcar comida',
        '1 / 2 comidas completadas',
        '400 / 1000 kcal consumidas',
        '2 / 2 comidas completadas',
        '1000 / 1000 kcal consumidas',
      ),
    ]) {
      testWidgets('tracks eaten meals, calories and day completion ($language)', (
        tester,
      ) async {
        _phoneSize(tester, width: 360);
        await tester.pumpWidget(
          _app(
            StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(progress1), findsNothing);
        expect(find.byTooltip(markTooltip), findsNWidgets(2));

        await tester.tap(find.byTooltip(markTooltip).first);
        await tester.pumpAndSettle();

        expect(find.text(progress1), findsOneWidget);
        expect(find.text(kcal1), findsOneWidget);
        expect(find.byTooltip(unmarkTooltip), findsOneWidget);

        await tester.ensureVisible(find.byTooltip(markTooltip).first);
        await tester.tap(find.byTooltip(markTooltip).first);
        await tester.pumpAndSettle();

        expect(find.text(progress2), findsOneWidget);
        expect(find.text(kcal2), findsOneWidget);
        expect(find.byTooltip(unmarkTooltip), findsNWidgets(2));
        // Day 1 chip shows completion check icon once all meals are eaten.
        expect(find.byIcon(Icons.check_circle), findsNWidgets(3));

        // Unmarking restores incomplete state.
        await tester.ensureVisible(find.byTooltip(unmarkTooltip).first);
        await tester.tap(find.byTooltip(unmarkTooltip).first);
        await tester.pumpAndSettle();
        expect(find.text(progress1), findsOneWidget);
        expect(find.byIcon(Icons.check_circle), findsOneWidget);
      });
    }

    for (final (language, title, dayOne, dayTwo, labels) in [
      (
        'en',
        'Macros eaten / planned',
        'Day 1',
        'Day 2',
        ['Protein', 'Carbs', 'Fat'],
      ),
      (
        'es',
        'Macros consumidos / previstos',
        'Día 1',
        'Día 2',
        ['Proteína', 'Carbos', 'Grasa'],
      ),
    ]) {
      testWidgets('shows eaten macros for the selected day ($language)', (
        tester,
      ) async {
        _phoneSize(tester, width: 360);
        final l10n = lookupAppLocalizations(Locale(language));
        await tester.pumpWidget(
          _app(
            StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );
        await tester.pumpAndSettle();

        void expectMacros(List<String> amounts) {
          expect(find.text(title), findsOneWidget);
          for (var i = 0; i < labels.length; i++) {
            expect(find.text('${labels[i]}: ${amounts[i]} g'), findsOneWidget);
          }
        }

        final mark = find.byTooltip(l10n.markMealCompleted);
        final unmark = find.byTooltip(l10n.unmarkMealCompleted);
        expect(find.text(title), findsNothing);

        await tester.tap(mark.first);
        await tester.pumpAndSettle();
        expectMacros(['20 / 65', '50 / 110', '10 / 25']);

        await tester.tap(find.text(dayTwo));
        await tester.pumpAndSettle();
        expect(find.text(title), findsNothing);
        await tester.tap(mark);
        await tester.pumpAndSettle();
        expectMacros(['30 / 30', '10 / 10', '20 / 20']);

        await tester.tap(find.text(dayOne));
        await tester.pumpAndSettle();
        expectMacros(['20 / 65', '50 / 110', '10 / 25']);
        await tester.tap(unmark);
        await tester.pumpAndSettle();
        expect(find.text(title), findsNothing);
      });
    }

    testWidgets('persists completed meals for the same plan only', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: days,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Mark meal as eaten').first);
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 meals completed'), findsOneWidget);

      // Reopen with the exact same plan: checkmark is restored.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: days,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 meals completed'), findsOneWidget);

      // A different plan does not inherit old checkmarks.
      const otherDays = [
        DietDay(
          dayNumber: 1,
          meals: [
            Meal(
              name: 'Desayuno',
              items: [MealItem('Tostadas', 40, 15, 5, 265)],
            ),
          ],
        ),
      ];
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: otherDays,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Unmark meal as eaten'), findsNothing);
    });

    test('preserveUnchangedCompletedMeals resets only the replaced meal or day', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        StepDietResult.completedMealsPrefsKey,
        jsonEncode({
          'diet': dietPlanSignature(days),
          'completed': ['0:0', '0:1', '1:0'],
        }),
      );

      final swappedMealDiet = [
        DietDay(
          dayNumber: 1,
          meals: [
            const Meal(
              name: 'Desayuno',
              items: [MealItem('Yogur', 20, 20, 5, 205)],
            ),
            days[0].meals[1],
          ],
        ),
        days[1],
      ];
      await StepDietResult.preserveUnchangedCompletedMeals(
        previousDiet: days,
        updatedDiet: swappedMealDiet,
        replacedDayIndex: 0,
        replacedMealIndex: 0,
      );
      final afterMealSwap =
          jsonDecode(prefs.getString(StepDietResult.completedMealsPrefsKey)!)
              as Map<String, dynamic>;
      expect(afterMealSwap['diet'], dietPlanSignature(swappedMealDiet));
      expect(afterMealSwap['completed'], ['0:1', '1:0']);

      final regeneratedDayDiet = [
        const DietDay(
          dayNumber: 1,
          meals: [
            Meal(
              name: 'Desayuno',
              items: [MealItem('Tortitas', 45, 25, 8, 352)],
            ),
          ],
        ),
        days[1],
      ];
      await StepDietResult.preserveUnchangedCompletedMeals(
        previousDiet: swappedMealDiet,
        updatedDiet: regeneratedDayDiet,
        replacedDayIndex: 0,
      );
      final afterDayRegen =
          jsonDecode(prefs.getString(StepDietResult.completedMealsPrefsKey)!)
              as Map<String, dynamic>;
      expect(afterDayRegen['diet'], dietPlanSignature(regeneratedDayDiet));
      expect(afterDayRegen['completed'], ['1:0']);
    });

    testWidgets('stale toggle after migration does not overwrite migrated progress', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: days,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();

      // Mark both meals on Day 1.
      await tester.tap(find.byTooltip('Mark meal as eaten').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byTooltip('Mark meal as eaten'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byTooltip('Mark meal as eaten').first);
      await tester.pumpAndSettle();

      // Migrate storage to an updated diet before the widget receives it.
      final swappedDiet = [
        DietDay(
          dayNumber: 1,
          meals: [
            const Meal(
              name: 'Desayuno',
              items: [MealItem('Yogur', 20, 20, 5, 205)],
            ),
            days[0].meals[1],
          ],
        ),
        days[1],
      ];
      await StepDietResult.preserveUnchangedCompletedMeals(
        previousDiet: days,
        updatedDiet: swappedDiet,
        replacedDayIndex: 0,
        replacedMealIndex: 0,
      );

      // A late tap on the old widget before didUpdateWidget must not overwrite
      // the migrated signature with the previous one.
      await tester.tap(find.byTooltip('Unmark meal as eaten').last);
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: swappedDiet,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 2 meals completed'), findsOneWidget);
      expect(find.text('600 / 805 kcal eaten'), findsOneWidget);
    });

    testWidgets('regenerating the full plan clears completed meals', (
      tester,
    ) async {
      const config = MealPlanConfig(
        targetProtein: 140,
        targetCarbs: 180,
        targetFat: 60,
        days: 1,
        mealsPerDay: 3,
        varietyLevel: 'medium',
        favorites: {},
        disliked: {},
        allergies: {},
      );
      final initialDiet = MealPlanner.generate(config);
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode({
          'schemaVersion': 2,
          'config': config.toJson(),
          'days': initialDiet.map((d) => d.toJson()).toList(),
        }),
        StepDietResult.completedMealsPrefsKey: jsonEncode({
          'diet': dietPlanSignature(initialDiet),
          'completed': [StepDietResult.mealCompletionKey(0, 0)],
        }),
      });

      await tester.pumpWidget(_app(const NutritionFlowScreen(), language: 'en'));
      await tester.pumpAndSettle();

      expect(find.text('1 / 3 meals completed'), findsOneWidget);

      await tester.tap(find.text('Regenerate'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StepDietResult.completedMealsPrefsKey), isNull);
      expect(find.textContaining('meals completed'), findsNothing);
    });

    testWidgets('discarding saved plan clears completed meals', (tester) async {
      final savedList = days.map((d) => d.toJson()).toList();
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode(savedList),
        StepDietResult.completedMealsPrefsKey: jsonEncode({
          'diet': dietPlanSignature(days),
          'completed': ['0:0'],
        }),
      });
      await _openSavedPlan(tester);
      expect(find.text('1 / 2 meals completed'), findsOneWidget);

      final l10n = AppLocalizations.of(
        tester.element(find.byType(NutritionFlowScreen)),
      )!;
      await tester.tap(find.text(l10n.restartFlow));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.discardPlanAction));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StepDietResult.completedMealsPrefsKey), isNull);
    });
  });

  group('Meal plan search', () {
    const days = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(name: 'Desayuno', items: [MealItem('Avena', 50, 20, 10, 400)]),
        ],
      ),
      DietDay(
        dayNumber: 2,
        meals: [
          Meal(
            name: 'Almuerzo',
            items: [
              MealItem(
                'Salmón al horno',
                10,
                30,
                20,
                340,
                nameEn: 'Baked salmon',
                ingredients: [
                  MealIngredient(
                    foodId: 'arroz',
                    name: 'Arroz',
                    category: FoodCategory.carb,
                    grams: 80,
                    carbs: 22,
                    protein: 2,
                    fat: 0,
                    calories: 96,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ];

    for (final (
          language,
          search,
          noResults,
          recipeQuery,
          ingredientQuery,
          recipe,
          meal,
          day,
        )
        in [
          (
            'en',
            'Search plan',
            'No matching recipes or ingredients',
            '  BAKED SALMON ',
            'Rice',
            'Baked salmon',
            'Lunch',
            'Day 2',
          ),
          (
            'es',
            'Buscar en el plan',
            'No se encontraron recetas ni ingredientes',
            '  SALMON ',
            'Arroz',
            'Salmón al horno',
            'Almuerzo',
            'Día 2',
          ),
        ]) {
      testWidgets('finds recipes and ingredients across days ($language)', (
        tester,
      ) async {
        _phoneSize(tester, width: 360);
        await tester.pumpWidget(
          _app(
            StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );

        expect(find.text(recipe), findsNothing);
        await tester.tap(find.text(search));
        await tester.pumpAndSettle();

        final field = find.byType(TextField);
        final result = find.widgetWithText(ListTile, recipe);
        for (final query in [recipeQuery, ingredientQuery]) {
          await tester.enterText(field, query);
          await tester.pumpAndSettle();
          expect(result, findsOneWidget);
          expect(find.text('$day · $meal'), findsOneWidget);
        }

        await tester.enterText(field, 'zzz');
        await tester.pumpAndSettle();
        expect(find.text(noResults), findsOneWidget);
        expect(result, findsNothing);

        await tester.enterText(field, ingredientQuery);
        await tester.pumpAndSettle();
        await tester.tap(result);
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text(recipe).hitTestable(), findsOneWidget);
      });
    }

    testWidgets('can reach search results with the landscape keyboard open', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(740, 460);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            resizeToAvoidBottomInset: false,
            body: StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
          ),
        ),
      );
      await tester.tap(find.text('Search plan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Rice');
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      await tester.pumpAndSettle();

      final dialog = find.byType(AlertDialog);
      final result = find.widgetWithText(ListTile, 'Baked salmon');
      expect(tester.takeException(), isNull);
      expect(result.hitTestable(), findsNothing);
      await tester.ensureVisible(result);
      await tester.pumpAndSettle();
      expect(result.hitTestable(), findsOneWidget);
      expect(tester.view.viewInsets.bottom, 280);
      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(find.text('Baked salmon'), findsOneWidget);
    });
  });

  group('Plan nutrition overview', () {
    const days = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Avena', 135.2, 84.51, 31.2, 1410)],
          ),
        ],
      ),
      DietDay(
        dayNumber: 2,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Huevos', 164.2, 89.51, 46.3, 1591)],
          ),
        ],
      ),
    ];

    for (final (language, overview, average, day2) in [
      ('en', 'Plan overview', 'Daily average', 'Day 2'),
      ('es', 'Resumen del plan', 'Promedio diario', 'Día 2'),
    ]) {
      testWidgets('shows plan averages and daily totals ($language)', (
        tester,
      ) async {
        _phoneSize(tester, width: 360);
        await tester.pumpWidget(
          _app(
            StepDietResult(
              dietDays: days,
              planConfig: language == 'en' ? _savedConfig() : null,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onRegenerateDay: (_) {},
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );
        await tester.tap(find.text(day2));
        await tester.pumpAndSettle();
        await tester.tap(find.text(overview));
        await tester.pumpAndSettle();

        final dialog = find.byType(AlertDialog);
        Finder dialogText(String value) =>
            find.descendant(of: dialog, matching: find.text(value));
        for (final label in [
          overview,
          average,
          language == 'en' ? 'Day 1' : 'Día 1',
          day2,
          '1501',
          '87',
          '150',
          '39',
          '1410',
          '85',
          '135',
          '31',
          '1591',
          '90',
          '164',
          '46',
        ]) {
          expect(dialogText(label), findsOneWidget);
        }
        if (language == 'en') {
          for (final value in ['2230', '150', '250', '70']) {
            expect(dialogText('Target: $value'), findsOneWidget);
          }
        } else {
          expect(
            find.descendant(
              of: dialog,
              matching: find.textContaining('Objetivo:'),
            ),
            findsNothing,
          );
        }

        final close = MaterialLocalizations.of(
          tester.element(dialog),
        ).closeButtonLabel;
        await tester.tap(dialogText(close));
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
        expect(find.text('1591'), findsOneWidget);
      });
    }

    testWidgets('opens a distant day and reveals its chip and first meal', (
      tester,
    ) async {
      _phoneSize(tester, width: 360);
      final plan = List.generate(
        30,
        (index) => DietDay(
          dayNumber: index + 1,
          meals: List.generate(
            6,
            (mealIndex) => Meal(
              name: 'Day ${index + 1} meal ${mealIndex + 1}',
              items: const [MealItem('Avena', 50, 20, 10, 400)],
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: plan,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();

      final day24 = find.text('Day 24');
      final meals = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      final position = tester.state<ScrollableState>(meals).position;
      expect(day24.hitTestable(), findsNothing);
      expect(find.text('Day 1 meal 1').hitTestable(), findsOneWidget);
      position.jumpTo(16);
      await tester.pumpAndSettle();
      expect(position.pixels, 16);

      await tester.tap(find.text('Plan overview'));
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      final row = find.descendant(of: dialog, matching: day24);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(day24.hitTestable(), findsOneWidget);
      expect(find.text('Day 24 meal 1').hitTestable(), findsOneWidget);
      expect(find.text('Day 1 meal 1'), findsNothing);
      expect(position.pixels, 0);
    });

    testWidgets('tapping the already-selected day closes the overview', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: days,
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      final day2 = find.text('Día 2');
      await tester.tap(day2);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Resumen del plan'));
      await tester.pumpAndSettle();

      final dialog = find.byType(AlertDialog);
      await tester.tap(find.descendant(of: dialog, matching: day2));
      await tester.pumpAndSettle();

      expect(dialog, findsNothing);
      expect(find.text('1591'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Copy selected day plan', () {
    const days = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(name: 'Desayuno', items: [MealItem('Avena (50g)', 0, 0, 0, 0)]),
        ],
      ),
      DietDay(
        dayNumber: 2,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [MealItem('Huevos (120g)', 0, 0, 0, 0)],
          ),
          Meal(
            name: 'Almuerzo',
            items: [
              MealItem('Pollo a la plancha (150g)', 0, 0, 0, 0),
              MealItem('Arroz (80g)', 0, 0, 0, 0),
            ],
          ),
        ],
      ),
    ];

    for (final (language, day, button, confirmation, expected) in [
      (
        'en',
        'Day 2',
        'Copy day plan',
        'Day plan copied',
        'Day 2\n\nBreakfast\n• Eggs (120g)\n\nLunch\n'
            '• Grilled chicken (150g)\n• Rice (80g)',
      ),
      (
        'es',
        'Día 2',
        'Copiar plan del día',
        'Plan del día copiado',
        'Día 2\n\nDesayuno\n• Huevos (120g)\n\nAlmuerzo\n'
            '• Pollo a la plancha (150g)\n• Arroz (80g)',
      ),
    ]) {
      testWidgets('copies only the selected day, grouped by meal ($language)', (
        tester,
      ) async {
        final messenger = tester.binding.defaultBinaryMessenger;
        final clipboardWrites = <MethodCall>[];
        messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') clipboardWrites.add(call);
          return null;
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StepDietResult(
                dietDays: days,
                isGenerating: false,
                onRegenerate: () {},
                onNewDiet: null,
                onGoToShoppingList: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(day));
        await tester.pumpAndSettle();
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(clipboardWrites.single.arguments, {'text': expected});
        expect(find.text(confirmation), findsOneWidget);
      });
    }

    for (final (language, day2, overview, copy, confirmation, expected) in [
      (
        'en',
        'Day 2',
        'Plan overview',
        'Copy full plan',
        'Full meal plan copied',
        'Day 1\n\nBreakfast\n• Oats (50g)\n\n'
            'Day 2\n\nBreakfast\n• Eggs (120g)\n\nLunch\n'
            '• Grilled chicken (150g)\n• Rice (80g)',
      ),
      (
        'es',
        'Día 2',
        'Resumen del plan',
        'Copiar plan completo',
        'Plan completo copiado',
        'Día 1\n\nDesayuno\n• Avena (50g)\n\n'
            'Día 2\n\nDesayuno\n• Huevos (120g)\n\nAlmuerzo\n'
            '• Pollo a la plancha (150g)\n• Arroz (80g)',
      ),
    ]) {
      testWidgets('copies all days in order from the overview ($language)', (
        tester,
      ) async {
        _phoneSize(tester, width: 360);
        final messenger = tester.binding.defaultBinaryMessenger;
        final clipboardWrites = <MethodCall>[];
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') clipboardWrites.add(call);
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await tester.pumpWidget(
          _app(
            StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
            language: language,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(day2));
        await tester.pumpAndSettle();
        await tester.tap(find.text(overview));
        await tester.pumpAndSettle();
        await tester.tap(find.text(copy));
        await tester.pumpAndSettle();

        expect(clipboardWrites.single.arguments, {'text': expected});
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text(confirmation), findsOneWidget);
        expect(
          find.textContaining(language == 'en' ? 'Eggs' : 'Huevos'),
          findsOneWidget,
        );
      });
    }

    testWidgets('meals remain reachable on a short result screen', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(480, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StepDietResult(
              dietDays: days,
              isGenerating: false,
              onRegenerate: () {},
              onNewDiet: null,
              onGoToShoppingList: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Day 2'));
      await tester.pumpAndSettle();

      final copy = find.text('Copy day plan').hitTestable();
      final meals = find.byWidgetPredicate(
        (widget) =>
            widget is Scrollable && widget.axisDirection == AxisDirection.down,
      );
      expect(copy, findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Rice (80g)').hitTestable(),
        30,
        scrollable: meals,
      );
      expect(find.text('Rice (80g)').hitTestable(), findsOneWidget);
      expect(copy, findsNothing);
    });

    testWidgets('copies a recipe with its scaled ingredients', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final clipboardWrites = <MethodCall>[];
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboardWrites.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final recipe = recipeById['macarrones_bolonesa']!;
      final dish = MealItem.fromRecipe(recipe, 1.5);
      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: [
              DietDay(
                dayNumber: 1,
                meals: [Meal(name: 'Almuerzo', items: [dish])],
              ),
            ],
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: null,
            onGoToShoppingList: () {},
          ),
          language: 'en',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy day plan'));
      await tester.pumpAndSettle();

      const en = Locale('en');
      final expected = StringBuffer('Day 1\n\nLunch\n• ${recipe.nameEn}');
      for (final ingredient in dish.ingredients) {
        final grams = ingredient.grams
            .toStringAsFixed(1)
            .replaceFirst(RegExp(r'\.0$'), '');
        expected.write('\n  - ${tr(ingredient.name, en)}: $grams g');
      }
      expect(clipboardWrites.single.arguments, {'text': expected.toString()});
    });
  });

  group('Discard saved plan', () {
    for (final dismissWithBack in [false, true]) {
      testWidgets(
        '${dismissWithBack ? 'Dismissing' : 'Canceling'} preserves the plan and shopping progress',
        (tester) async {
          final savedPlan = jsonEncode(_savedDays);
          final prefs = await _openPlanWithCheckedShopping(tester, 'en');
          final shoppingProgress = prefs.getString(
            StepShoppingList.checkedItemsPrefsKey,
          );

          await tester.tap(find.text('Day 2'));
          await tester.pumpAndSettle();
          expect(find.text('1379'), findsOneWidget);

          await tester.tap(find.text('Preferences'));
          await tester.pumpAndSettle();
          expect(find.text('Discard meal plan?'), findsOneWidget);
          expect(
            find.textContaining('meal plan and shopping list progress'),
            findsOneWidget,
          );

          if (dismissWithBack) {
            await tester.binding.handlePopRoute();
          } else {
            final dialogContext = tester.element(find.byType(AlertDialog));
            final cancelLabel =
                MaterialLocalizations.of(dialogContext).cancelButtonLabel;
            await tester.tap(find.text(cancelLabel));
          }
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(find.text('1379'), findsOneWidget);
          expect(prefs.getString('saved_diet'), savedPlan);
          expect(
            prefs.getString(StepShoppingList.checkedItemsPrefsKey),
            shoppingProgress,
          );

          await tester.tap(find.text('SHOPPING'));
          await tester.pumpAndSettle();
          expect(find.text('1 / 1 purchased'), findsOneWidget);
        },
      );
    }

    testWidgets('Confirming clears the plan and its shopping ingredients', (tester) async {
      final prefs = await _openPlanWithCheckedShopping(tester, 'es');

      await tester.tap(find.text('Preferencias'));
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar el plan de comidas?'), findsOneWidget);
      expect(
        find.textContaining('progreso de la lista de la compra'),
        findsOneWidget,
      );
      expect(prefs.getString('saved_diet'), isNotNull);
      expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), isNotNull);

      await tester.tap(find.text('Descartar plan'));
      await tester.pumpAndSettle();

      expect(find.text('¿Tienes alergias?'), findsOneWidget);
      expect(prefs.getString('saved_diet'), isNull);
      expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), isNull);

      await tester.tap(find.text('COMPRA'));
      await tester.pumpAndSettle();
      expect(find.text('Sin lista de compra'), findsOneWidget);
      expect(find.text('Copiar lista de la compra'), findsNothing);
      expect(find.text('Añadir artículo personalizado'), findsOneWidget);
    });
  });

  testWidgets('System Back steps through the visible nutrition wizard', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lactose'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    expect(find.text("What don't you like?"), findsOneWidget);

    await tester.tap(find.text('SHOPPING'));
    await tester.pumpAndSettle();
    expect(await tester.binding.handlePopRoute(), isFalse);
    await tester.pumpAndSettle();

    await tester.tap(find.text('NUTRITION'));
    await tester.pumpAndSettle();
    expect(find.text("What don't you like?"), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('What do you like to eat?'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Do you have allergies?'), findsOneWidget);
    expect(
      tester.widget<StepAllergies>(find.byType(StepAllergies)).allergies,
      contains('Lactosa'),
    );
    expect(await tester.binding.handlePopRoute(), isFalse);
  });

  testWidgets('Food search uses English names and preserves wizard selections', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionFlowScreen(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fish'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    final search = find.byType(TextField);
    expect(find.text('Search foods'), findsOneWidget);
    await tester.enterText(search, '  ChIcKeN  ');
    await tester.pumpAndSettle();
    expect(find.text('Chicken'), findsOneWidget);
    expect(find.text('Pork'), findsNothing);
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();

    await tester.enterText(search, 'tuna');
    await tester.pumpAndSettle();
    expect(find.text('No matching foods'), findsOneWidget);
    expect(find.text('Tuna'), findsNothing);

    await tester.tap(find.byTooltip('Clear food search'));
    await tester.pumpAndSettle();
    expect(find.text('No matching foods'), findsNothing);
    expect(
      tester.widget<StepFavorites>(find.byType(StepFavorites)).favorites,
      {'Pollo'},
    );

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(search, 'chicken');
    await tester.pumpAndSettle();
    expect(find.text('No matching foods'), findsOneWidget);
    expect(find.text('Chicken'), findsNothing);
    await tester.enterText(search, 'pOrK');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pork'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<StepDisliked>(find.byType(StepDisliked)).disliked,
      {'Cerdo'},
    );
  });

  testWidgets('Favorites filter shows only selected foods and combines with search', (
    tester,
  ) async {
    _phoneSize(tester, width: 360);
    final favorites = <String>{'Pollo', 'Avena'};
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => StepFavorites(
            favorites: favorites,
            allergies: const {},
            allergyExceptions: const {},
            onFavoritesChanged: (_) => setState(() {}),
          ),
        ),
        language: 'en',
      ),
    );

    final filter = find.widgetWithText(FilterChip, 'Show only selected foods');
    expect(tester.widget<FilterChip>(filter).selected, isFalse);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(filter).selected, isTrue);
    expect(find.text('Chicken'), findsOneWidget);
    expect(find.text('Oats'), findsOneWidget);
    expect(find.text('Pork'), findsNothing);

    final search = find.byType(TextField);
    await tester.enterText(search, 'pork');
    await tester.pumpAndSettle();
    expect(find.text('No matching foods'), findsOneWidget);
    expect(find.text('Pork'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('No matching foods'), findsNothing);
    expect(find.text('Pork'), findsOneWidget);
    expect(favorites, {'Pollo', 'Avena'});
  });

  testWidgets('Dislikes filter updates when the last food is deselected', (
    tester,
  ) async {
    _phoneSize(tester, width: 360);
    final disliked = <String>{'Cerdo'};
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => StepDisliked(
            disliked: disliked,
            allergies: const {},
            allergyExceptions: const {},
            onDislikedChanged: (_) => setState(() {}),
          ),
        ),
      ),
    );

    final filter = find.widgetWithText(
      FilterChip,
      'Mostrar solo los alimentos seleccionados',
    );
    await tester.tap(filter);
    await tester.pumpAndSettle();
    expect(find.text('Cerdo'), findsOneWidget);
    expect(find.text('Pollo'), findsNothing);
    await tester.tap(find.text('Cerdo'));
    await tester.pumpAndSettle();
    expect(disliked, isEmpty);
    expect(find.text('Cerdo'), findsNothing);
    expect(find.text('Aún no hay alimentos seleccionados'), findsOneWidget);
    expect(tester.widget<FilterChip>(filter).selected, isTrue);
  });

  testWidgets('Rice cakes and soy drink can be favorites and dislikes', (
    tester,
  ) async {
    var favorites = <String>{};
    var disliked = <String>{};
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => StepFavorites(
            favorites: favorites,
            allergies: const {'Gluten', 'Lactosa'},
            allergyExceptions: const {},
            onFavoritesChanged: (v) => setState(() => favorites = v),
          ),
        ),
        language: 'en',
      ),
    );
    await tester.enterText(find.byType(TextField), 'rice cakes');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rice cakes'));
    await tester.pumpAndSettle();
    expect(favorites, {'Tortitas de arroz'});

    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => StepDisliked(
            disliked: disliked,
            allergies: const {},
            allergyExceptions: const {},
            onDislikedChanged: (v) => setState(() => disliked = v),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'soja');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bebida de soja'));
    await tester.pumpAndSettle();
    expect(disliked, {'Bebida de soja'});
  });

  testWidgets('Spanish food search ignores accents and allows allergy exceptions', (
    tester,
  ) async {
    final disliked = <String>{'Cerdo'};
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => StepDisliked(
              disliked: disliked,
              allergies: const {'Pescado'},
              allergyExceptions: const {'Salmón'},
              onDislikedChanged: (_) => setState(() {}),
            ),
          ),
        ),
      ),
    );

    final search = find.byType(TextField);
    expect(find.text('Buscar alimentos'), findsOneWidget);
    await tester.enterText(search, 'SALMON');
    await tester.pumpAndSettle();
    expect(find.text('Salmón'), findsOneWidget);
    await tester.tap(find.text('Salmón'));
    await tester.pumpAndSettle();
    expect(disliked, {'Cerdo', 'Salmón'});

    await tester.enterText(search, 'ATUN');
    await tester.pumpAndSettle();
    expect(find.text('No se encontraron alimentos'), findsOneWidget);
    expect(find.text('Atún'), findsNothing);
    expect(disliked, {'Cerdo', 'Salmón'});
  });

  testWidgets('Full nutrition flow generates diet', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    List<DietDay>? capturedDiet;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NutritionFlowScreen(
            onDietChanged: (diet) => capturedDiet = diet,
          ),
        ),
      ),
    );

    // Step 0: Allergies
    expect(find.text('¿Tienes alergias?'), findsOneWidget);

    // Advance to Step 1: Favorites
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué te gusta comer?'), findsOneWidget);

    // Advance to Step 2: Disliked
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué no te gusta?'), findsOneWidget);

    // Advance to Step 3: Macros
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Configura tus macros'), findsOneWidget);

    // Advance to Step 4: Days
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    // Advance to Step 5: Plan Config
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Configura tu plan'), findsOneWidget);

    // Generate Diet (step 5 → step 6)
    expect(find.text('Generar Dieta'), findsOneWidget);
    await tester.tap(find.text('Generar Dieta'));
    await tester.pump(); // process setState

    // StepDietResult is now DIRECTLY rendered (not in PageView)
    // Should show loading state immediately
    expect(find.text('Preparando tu menú de platos...'), findsOneWidget);

    // Wait for Future.delayed(500ms) to fire and generation to complete
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    // Diet should be generated and callback called
    expect(capturedDiet, isNotNull, reason: 'Diet should have been generated');
    expect(capturedDiet!.length, 7);

    // StepDietResult should show the diet
    expect(find.text('Día 1'), findsOneWidget);
    expect(find.text('Regenerar'), findsOneWidget);
    expect(find.text('Compra'), findsOneWidget);
    expect(find.text('${capturedDiet!.first.totalCalories}'), findsOneWidget);
    expect(find.text('Objetivo: 2543'), findsOneWidget);
    expect(find.text('Objetivo: 126'), findsOneWidget);
    expect(find.text('Objetivo: 332'), findsOneWidget);
    expect(find.text('Objetivo: 79'), findsOneWidget);
  });

  testWidgets('Regenerating after reload keeps the saved plan settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    List<DietDay>? diet;
    final app = MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NutritionFlowScreen(onDietChanged: (value) => diet = value),
    );
    await tester.pumpWidget(app);
    await tester.tap(find.text('Pescado'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    expect(find.text('DÍAS'), findsOneWidget);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(1);
    await tester.pump();
    expect(find.text('DÍA'), findsOneWidget);
    expect(find.text('DÍAS'), findsNothing);
    tester.widget<Slider>(find.byType(Slider)).onChanged!(2);
    await tester.pump();
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generar Dieta'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(diet, hasLength(2));

    await tester.pumpWidget(const SizedBox.shrink());
    diet = null;
    await tester.pumpWidget(app);
    await tester.pumpAndSettle();
    expect(diet, hasLength(2));

    await tester.tap(find.text('Regenerar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(diet, hasLength(2));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('saved_diet'), contains('"allergies":["Pescado"]'));
  });

  testWidgets('Reloaded targets stay fixed as daily totals change', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'saved_diet': jsonEncode({
        'diet': _savedDays,
        'config': {
          'targetProtein': 123,
          'targetCarbs': 234,
          'targetFat': 45,
          'days': 2,
          'mealsPerDay': 3,
          'varietyLevel': 'medium',
          'favorites': [],
          'allergies': [],
          'allergyExceptions': [],
          'disliked': [],
        },
      }),
    });
    await _openSavedPlan(tester);

    const targets = [
      'Target: 1833',
      'Target: 123',
      'Target: 234',
      'Target: 45',
    ];
    const firstDayTotals = ['1234', '83', '187', '22'];
    const secondDayTotals = ['1379', '96', '208', '31'];
    for (final text in [...targets, ...firstDayTotals]) {
      expect(find.text(text), findsOneWidget);
    }

    await tester.tap(find.text('Day 2'));
    await tester.pumpAndSettle();

    for (final text in [...targets, ...secondDayTotals]) {
      expect(find.text(text), findsOneWidget);
    }
    for (final text in firstDayTotals) {
      expect(find.text(text), findsNothing);
    }
  });

  for (final saved in [
    _savedDays,
    {'diet': _savedDays},
  ]) {
    testWidgets(
      'Saved plan without config shows totals only (${saved is List ? 'list' : 'object'})',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'saved_diet': jsonEncode(saved),
        });
        await _openSavedPlan(tester);

        for (final text in ['Day 1', '1234', '83', '187', '22']) {
          expect(find.text(text), findsOneWidget);
        }
        expect(find.textContaining('Target:'), findsNothing);
        expect(find.text('Swap day'), findsNothing);
      },
    );
  }

  group('Swap selected day', () {
    for (final (language, dayLabel, buttonLabel, snackbarText) in [
      ('en', 'Day 2', 'Swap day', 'Day 2 updated'),
      ('es', 'Día 2', 'Cambiar día', 'Día 2 actualizado'),
    ]) {
      testWidgets(
        'replaces only the selected day, persists it, and updates shopping ($language)',
        (tester) async {
          const config = MealPlanConfig(
            targetProtein: 140,
            targetCarbs: 180,
            targetFat: 50,
            days: 2,
            mealsPerDay: 3,
            varietyLevel: 'medium',
            favorites: {},
            allergies: {},
            disliked: {},
          );
          final initialSaved = {
            'diet': _savedDays,
            'config': config.toJson(),
          };
          SharedPreferences.setMockInitialValues({
            'saved_diet': jsonEncode(initialSaved),
          });

          await tester.binding.setSurfaceSize(const Size(800, 900));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const MainShell(),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text(dayLabel));
          await tester.pumpAndSettle();
          expect(find.text('1379'), findsOneWidget);

          await tester.tap(find.text(buttonLabel));
          await tester.pumpAndSettle();

          expect(find.text(snackbarText), findsOneWidget);

          final prefs = await SharedPreferences.getInstance();
          final decoded =
              jsonDecode(prefs.getString('saved_diet')!) as Map<String, dynamic>;
          expect(decoded['schemaVersion'], 2);
          final savedDiet = (decoded['days'] as List)
              .map((d) => DietDay.fromJson(d as Map<String, dynamic>))
              .toList();
          expect(savedDiet.length, 2);
          // Day 1 stays untouched
          expect(savedDiet[0].dayNumber, 1);
          expect(savedDiet[0].totalCalories, 1234);
          expect(savedDiet[0].meals.single.items.single.name, 'Avena');
          // Day 2 was regenerated with 3 meals from config
          expect(savedDiet[1].dayNumber, 2);
          expect(savedDiet[1].meals.length, 3);

          // Shopping tab updates to reflect the newly generated day's ingredients
          final l10n =
              AppLocalizations.of(tester.element(find.byType(MainShell)))!;
          await tester.tap(find.text(l10n.tabShopping));
          await tester.pumpAndSettle();
          expect(find.text(l10n.purchasedProgress(0, 1)), findsNothing);
        },
      );
    }

    testWidgets(
      'preserves checked shopping items whose quantity did not increase',
      (tester) async {
        const config = MealPlanConfig(
          targetProtein: 140,
          targetCarbs: 180,
          targetFat: 50,
          days: 2,
          mealsPerDay: 3,
          varietyLevel: 'medium',
          favorites: {},
          allergies: {},
          // Keep Avena out of Day 2 so Day 1's Avena quantity stays identical
          disliked: {'Avena'},
        );
        final initialDays = const [
          DietDay(
            dayNumber: 1,
            meals: [
              Meal(
                name: 'Desayuno',
                items: [MealItem('Avena (100g)', 60, 13, 7, 380, grams: 100)],
              ),
            ],
          ),
          DietDay(
            dayNumber: 2,
            meals: [
              Meal(
                name: 'Desayuno',
                items: [MealItem('Arroz (100g)', 80, 7, 1, 360, grams: 100)],
              ),
            ],
          ),
        ];
        SharedPreferences.setMockInitialValues({
          'saved_diet': jsonEncode({
            'diet': initialDays.map((d) => d.toJson()).toList(),
            'config': config.toJson(),
          }),
        });

        await tester.binding.setSurfaceSize(const Size(800, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MainShell(),
          ),
        );
        await tester.pumpAndSettle();

        final l10n =
            AppLocalizations.of(tester.element(find.byType(MainShell)))!;
        await tester.tap(find.text(l10n.tabShopping));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Avena'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.purchasedProgress(1, 2)), findsOneWidget);

        await tester.tap(find.text(l10n.tabNutrition));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Día 2'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cambiar día'));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.tabShopping));
        await tester.pumpAndSettle();
        // Avena stayed checked (at least 1 purchased item preserved)
        expect(find.textContaining('0 / '), findsNothing);
        expect(find.textContaining('1 / '), findsOneWidget);
      },
    );
  });

  group('Swap a single meal', () {
    for (final (language, buttonLabel, snackbarText) in [
      ('en', 'Swap meal', 'Lunch: new option'),
      ('es', 'Cambiar comida', 'Almuerzo: nueva opción'),
    ]) {
      testWidgets(
        'replaces only the tapped meal and persists it ($language)',
        (tester) async {
          const config = MealPlanConfig(
            targetProtein: 140,
            targetCarbs: 180,
            targetFat: 50,
            days: 1,
            mealsPerDay: 3,
            varietyLevel: 'medium',
            favorites: {},
            allergies: {},
            disliked: {},
          );
          final day = MealPlanner.generateDay(
            config,
            dayNumber: 1,
            random: Random(4),
          );
          SharedPreferences.setMockInitialValues({
            'saved_diet': jsonEncode({
              'diet': [day.toJson()],
              'config': config.toJson(),
            }),
          });

          await tester.binding.setSurfaceSize(const Size(800, 1400));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(language),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const MainShell(),
            ),
          );
          await tester.pumpAndSettle();

          final swapButtons = find.byTooltip(buttonLabel);
          expect(swapButtons, findsNWidgets(3));
          await tester.tap(swapButtons.at(1));
          await tester.pumpAndSettle();

          expect(find.text(snackbarText), findsOneWidget);

          final prefs = await SharedPreferences.getInstance();
          final decoded =
              jsonDecode(prefs.getString('saved_diet')!) as Map<String, dynamic>;
          final saved = DietDay.fromJson(
            (decoded['days'] as List).single as Map<String, dynamic>,
          );
          List<String> names(Meal meal) =>
              meal.items.map((i) => i.name).toList();
          expect(saved.meals.length, 3);
          expect(names(saved.meals[0]), names(day.meals[0]));
          expect(names(saved.meals[2]), names(day.meals[2]));
          expect(saved.meals[1].name, 'Almuerzo');
          expect(names(saved.meals[1]), isNot(names(day.meals[1])));
        },
      );
    }

    testWidgets('hides the swap button when the plan has no saved settings', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode({'diet': _savedDays}),
      });
      await _openSavedPlan(tester);
      expect(find.byTooltip('Swap meal'), findsNothing);
    });
  });

  group('Persist nutrition preferences', () {
    testWidgets(
      'restores wizard preferences after restart and returning to Preferences',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(800, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const app = MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NutritionFlowScreen(),
        );
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        // Step 0: Select allergy + exception
        await tester.tap(find.text('Pescado'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Salmón'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 1: Select favorite
        await tester.enterText(find.byType(TextField), 'pollo');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pollo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 2: Select disliked
        await tester.enterText(find.byType(TextField), 'cerdo');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cerdo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 3: Auto macros inputs
        await tester.tap(find.text('💪 Ganar músculo'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('♀ Mujer'));
        await tester.pumpAndSettle();
        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), '32');
        await tester.enterText(fields.at(1), '62');
        await tester.enterText(fields.at(2), '165');
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('🏋️ Activa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('🏋️ Activa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 4: Days
        await tester.tap(find.text('14 días'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 5: Meals per day + variety
        await tester.tap(find.text('4'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Alta'));
        await tester.pumpAndSettle();

        // Generate diet
        await tester.tap(find.text('Generar Dieta'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.text('Día 1'), findsOneWidget);

        // Simulate app restart
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();
        expect(find.text('Día 1'), findsOneWidget);

        // Return to Preferences (discard plan)
        await tester.tap(find.text('Preferencias'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Descartar plan'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        // Step 0: Allergies + exceptions restored
        final allergiesWidget = tester.widget<StepAllergies>(
          find.byType(StepAllergies),
        );
        expect(allergiesWidget.allergies, {'Pescado'});
        expect(allergiesWidget.allergyExceptions, {'Salmón'});

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 1: Favorites restored
        final favoritesWidget = tester.widget<StepFavorites>(
          find.byType(StepFavorites),
        );
        expect(favoritesWidget.favorites, {'Pollo'});

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 2: Disliked restored
        final dislikedWidget = tester.widget<StepDisliked>(
          find.byType(StepDisliked),
        );
        expect(dislikedWidget.disliked, {'Cerdo'});

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 3: Auto macros restored
        final macrosWidget = tester.widget<StepMacrosConfig>(
          find.byType(StepMacrosConfig),
        );
        expect(macrosWidget.autoMacros, isTrue);
        expect(macrosWidget.goal, 'gain');
        expect(macrosWidget.sex, 'female');
        expect(macrosWidget.autoInputs.age, '32');
        expect(macrosWidget.autoInputs.weight, '62');
        expect(macrosWidget.autoInputs.height, '165');
        expect(macrosWidget.activityLevel, 'active');

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 4: Days restored
        final daysWidget = tester.widget<StepDaysSelection>(
          find.byType(StepDaysSelection),
        );
        expect(daysWidget.days, 14);

        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();

        // Step 5: Plan config restored
        final planWidget = tester.widget<StepPlanConfig>(
          find.byType(StepPlanConfig),
        );
        expect(planWidget.mealsPerDay, 4);
        expect(planWidget.varietyLevel, 'high');
      },
    );

    testWidgets(
      'preserves manual macro settings across restart even without generating a diet',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(800, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        const app = MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NutritionFlowScreen(),
        );
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text('Continue'));
          await tester.pumpAndSettle();
        }

        await tester.tap(find.text('Manual'));
        await tester.pumpAndSettle();

        final sliders = find.byType(Slider);
        tester.widget<Slider>(sliders.at(0)).onChanged!(210);
        tester.widget<Slider>(sliders.at(1)).onChanged!(260);
        tester.widget<Slider>(sliders.at(2)).onChanged!(65);
        await tester.pumpAndSettle();

        // Restart without generating a diet
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(app);
        await tester.pumpAndSettle();

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text('Continue'));
          await tester.pumpAndSettle();
        }

        final macrosWidget = tester.widget<StepMacrosConfig>(
          find.byType(StepMacrosConfig),
        );
        expect(macrosWidget.autoMacros, isFalse);
        expect(macrosWidget.protein, 210);
        expect(macrosWidget.carbs, 260);
        expect(macrosWidget.fat, 65);
      },
    );

    testWidgets(
      'hydrates preferences from legacy saved_diet config when saved_preferences is absent',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'saved_diet': jsonEncode({
            'diet': _savedDays,
            'config': {
              'targetProtein': 185,
              'targetCarbs': 240,
              'targetFat': 55,
              'days': 10,
              'mealsPerDay': 6,
              'varietyLevel': 'low',
              'favorites': ['Pollo'],
              'allergies': ['Lactosa'],
              'allergyExceptions': [],
              'disliked': ['Cerdo'],
            },
          }),
        });
        await _openSavedPlan(tester);

        await tester.tap(find.text('Preferences'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard plan'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();

        final allergiesWidget = tester.widget<StepAllergies>(
          find.byType(StepAllergies),
        );
        expect(allergiesWidget.allergies, {'Lactosa'});

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<StepFavorites>(find.byType(StepFavorites)).favorites,
          {'Pollo'},
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<StepDisliked>(find.byType(StepDisliked)).disliked,
          {'Cerdo'},
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        final macrosWidget = tester.widget<StepMacrosConfig>(
          find.byType(StepMacrosConfig),
        );
        expect(macrosWidget.autoMacros, isFalse);
        expect(macrosWidget.protein, 185);
        expect(macrosWidget.carbs, 240);
        expect(macrosWidget.fat, 55);

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<StepDaysSelection>(find.byType(StepDaysSelection)).days,
          10,
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        final planWidget = tester.widget<StepPlanConfig>(
          find.byType(StepPlanConfig),
        );
        expect(planWidget.mealsPerDay, 6);
        expect(planWidget.varietyLevel, 'low');

        // Confirm legacy preferences were persisted on discard
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(NutritionFlowScreen.preferencesPrefsKey), isNotNull);
      },
    );

    testWidgets(
      'sanitizes out-of-range and malformed saved_preferences safely',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          NutritionFlowScreen.preferencesPrefsKey: jsonEncode({
            'allergies': ['Gluten', 123],
            'autoMacros': false,
            'goal': 'invalid_goal',
            'sex': 'other',
            'activityLevel': 'extreme',
            'protein': 9999,
            'carbs': -20,
            'fat': 5,
            'days': 99,
            'mealsPerDay': 12,
            'varietyLevel': 'ultra',
          }),
        });
        await tester.binding.setSurfaceSize(const Size(800, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NutritionFlowScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.widget<StepAllergies>(find.byType(StepAllergies)).allergies,
          {'Gluten'},
        );

        for (var i = 0; i < 3; i++) {
          await tester.tap(find.text('Continue'));
          await tester.pumpAndSettle();
        }
        final macrosWidget = tester.widget<StepMacrosConfig>(
          find.byType(StepMacrosConfig),
        );
        expect(macrosWidget.autoMacros, isFalse);
        expect(macrosWidget.protein, StepMacrosConfig.proteinRange.max);
        expect(macrosWidget.carbs, StepMacrosConfig.carbsRange.min);
        expect(macrosWidget.fat, StepMacrosConfig.fatRange.min);
        expect(macrosWidget.goal, 'maintain');
        expect(macrosWidget.sex, 'male');
        expect(macrosWidget.activityLevel, 'moderate');

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<StepDaysSelection>(find.byType(StepDaysSelection)).days,
          30,
        );

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        final planWidget = tester.widget<StepPlanConfig>(
          find.byType(StepPlanConfig),
        );
        expect(planWidget.mealsPerDay, 5);
        expect(planWidget.varietyLevel, 'medium');
      },
    );
  });

  // ─── Recipes from the 1.0.7 catalog ────────────────────────────────

  testWidgets(
    'full flow generates, displays and saves dishes and preferences',
    (tester) async {
      _phoneSize(tester);
      List<DietDay>? captured;
      await tester.pumpWidget(
        _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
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
      // The dish comes first; loose foods may complete the meal.
      final firstDish = captured!.first.meals.first.items.first;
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

  testWidgets('a plan saved by 1.0.7 loads and regenerates with its filters', (
    tester,
  ) async {
    _phoneSize(tester);
    final config = _savedConfig();
    final initial = MealPlanner.generate(config, random: Random(1));
    // Exact format written by the 1.0.7 release on Google Play.
    SharedPreferences.setMockInitialValues({
      'saved_diet': jsonEncode({
        'schemaVersion': 2,
        'config': config.toJson(),
        'days': initial.map((d) => d.toJson()).toList(),
      }),
    });
    List<DietDay>? captured;
    await tester.pumpWidget(
      _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
    );
    await tester.pumpAndSettle();
    expect(captured, hasLength(3));
    expect(
      captured!.first.meals.first.items.single.recipeId,
      initial.first.meals.first.items.single.recipeId,
    );
    expect(find.text('Cambiar día'), findsOneWidget);
    expect(find.byTooltip('Cambiar comida'), findsWidgets);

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
      _phoneSize(tester);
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
        _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pollo a la plancha (150g)'), findsOneWidget);
      await tester.tap(find.text('Regenerar'));
      await tester.pumpAndSettle();
      expect(find.text('¿Descartar el plan de comidas?'), findsOneWidget);
      await tester.tap(find.text('Descartar plan'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('¿Tienes alergias?'), findsOneWidget);
      expect(
        find.textContaining('Esta dieta antigua no guardaba'),
        findsOneWidget,
      );
      expect(captured, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable recipes show actionable error without a partial plan',
    (tester) async {
      _phoneSize(tester);
      final blocked = _savedConfig(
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
      await tester.pumpWidget(_app(const NutritionFlowScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preferencias'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar plan'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      // Master's warning first: every macro category is empty.
      expect(find.text('Categorías sin alimentos'), findsOneWidget);
      for (final category in ['Proteínas', 'Carbohidratos', 'Grasas']) {
        expect(find.text(category), findsOneWidget);
      }
      await tester.tap(find.text('Generar igualmente'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      // Master generates right away; with no food at all nothing can be
      // made, so the result step explains why and saves no partial plan.
      expect(find.text('Categorías sin alimentos'), findsNothing);
      expect(find.text('Faltan platos compatibles'), findsNothing);
      expect(
        find.textContaining(
          'No hay recetas compatibles para: Desayuno, Media mañana, '
          'Almuerzo, Merienda, Cena',
        ),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('saved_diet'), isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Generar igualmente makes a plan of loose foods without the empty category',
    (tester) async {
      _phoneSize(tester);
      final fats = foodDatabase
          .where((food) => food.category == FoodCategory.fat)
          .map((food) => food.name)
          .toSet();
      SharedPreferences.setMockInitialValues({
        NutritionFlowScreen.preferencesPrefsKey: jsonEncode({
          'disliked': fats.toList(),
          'days': 2,
          'mealsPerDay': 4,
        }),
      });
      List<DietDay>? captured;
      await tester.pumpWidget(
        _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      expect(find.text('Categorías sin alimentos'), findsOneWidget);
      expect(find.text('Grasas'), findsOneWidget);
      await tester.tap(find.text('Generar igualmente'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Faltan platos compatibles'), findsNothing);
      expect(captured, hasLength(2));
      for (final day in captured!) {
        expect(day.meals, hasLength(4));
        for (final meal in day.meals) {
          expect(meal.items, isNotEmpty, reason: meal.name);
          for (final item in meal.items) {
            final foods = item.recipeId == null
                ? [foodById[item.foodId]!]
                : item.ingredients.map((i) => foodById[i.foodId]!);
            for (final food in foods) {
              expect(food.category, isNot(FoodCategory.fat), reason: item.name);
            }
          }
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'meals without a dish keep the 1.0.7 notice and can use loose foods',
    (tester) async {
      _phoneSize(tester);
      // These dislikes leave no snack dish, but every macro category keeps
      // foods and breakfasts and mains keep their dishes.
      const noSnackDish = {
        'Almendras',
        'Mantequilla de cacahuete',
        'Naranja',
        'Plátano',
        'Queso cottage',
        'Tahini',
        'Tomate',
      };
      SharedPreferences.setMockInitialValues({
        NutritionFlowScreen.preferencesPrefsKey: jsonEncode({
          'disliked': noSnackDish.toList(),
          'days': 1,
          'mealsPerDay': 5,
        }),
      });
      List<DietDay>? captured;
      await tester.pumpWidget(
        _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      expect(find.text('Categorías sin alimentos'), findsNothing);
      expect(find.text('Faltan platos compatibles'), findsOneWidget);
      expect(find.textContaining('Media mañana, Merienda'), findsOneWidget);
      expect(find.textContaining('alimentos sueltos'), findsOneWidget);
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Configura tu plan'), findsOneWidget);
      expect(captured, isNull);

      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Generar igualmente'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final day = captured!.single;
      for (final meal in day.meals) {
        final isSnack = meal.name == 'Media mañana' || meal.name == 'Merienda';
        expect(
          meal.items.any((i) => i.recipeId != null),
          !isSnack,
          reason: meal.name,
        );
        for (final item in meal.items.where((i) => i.recipeId == null)) {
          expect(noSnackDish, isNot(contains(foodById[item.foodId]!.name)));
        }
        if (isSnack) {
          // A loose-food snack keeps master's budget: 65–135 % of its share.
          expect(
            meal.totalCalories / day.totalCalories,
            inInclusiveRange(0.04, 0.16),
            reason: meal.items.map((i) => i.name).join(' + '),
          );
        }
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'all 106 foods can be favorites or dislikes; only allergies drop them',
    (tester) async {
      _phoneSize(tester);
      expect(foodDatabase, hasLength(106));
      SharedPreferences.setMockInitialValues({
        NutritionFlowScreen.preferencesPrefsKey: jsonEncode({
          'favorites': ['Mango', 'Pollo', 'Gambas'],
          'disliked': ['Cordero', 'Sandía'],
        }),
      });
      await tester.pumpWidget(_app(const NutritionFlowScreen()));
      await tester.pumpAndSettle();
      // Gambas has the Mariscos allergen: that favorite goes, the rest stay.
      await tester.tap(find.text('Mariscos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<StepFavorites>(find.byType(StepFavorites)).favorites,
        {'Mango', 'Pollo'},
      );
      // A food that no dish uses is offered too.
      await tester.enterText(find.byType(TextField), 'cerezas');
      await tester.pumpAndSettle();
      expect(find.text('Cerezas'), findsOneWidget);
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<StepDisliked>(find.byType(StepDisliked)).disliked,
        {'Cordero', 'Sandía'},
      );
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(
        prefs.getString(NutritionFlowScreen.preferencesPrefsKey)!,
      ) as Map<String, dynamic>;
      expect(Set.of(saved['favorites'] as List), {'Mango', 'Pollo'});
      expect(Set.of(saved['disliked'] as List), {'Cordero', 'Sandía'});
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['es', 'en']) {
    testWidgets('$language: loose foods show, copy and add to the list', (
      tester,
    ) async {
      _phoneSize(tester);
      final turkey = foodById['pavo']!;
      final plan = [
        DietDay(
          dayNumber: 1,
          meals: [
            Meal(
              name: 'Almuerzo',
              items: [
                MealItem.fromRecipe(recipeById['macarrones_bolonesa']!, 1),
                MealItem(
                  'Pavo a la plancha (175g)',
                  turkey.carbsForGrams(175),
                  turkey.proteinForGrams(175),
                  turkey.fatForGrams(175),
                  turkey.caloriesForGrams(175),
                  grams: 175,
                  foodId: turkey.id,
                ),
              ],
            ),
          ],
        ),
      ];
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        _app(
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
      final label = language == 'es'
          ? 'Pavo a la plancha (175g)'
          : 'Grilled turkey (175g)';
      expect(find.text(label), findsOneWidget);
      await tester.tap(find.byIcon(Icons.copy_outlined));
      await tester.pumpAndSettle();
      expect(copied, contains('• $label'));

      await tester.pumpWidget(
        _app(StepShoppingList(dietDays: plan), language: language),
      );
      await tester.pumpAndSettle();
      expect(find.text(language == 'es' ? 'Pavo' : 'Turkey'), findsOneWidget);
      expect(find.text('175 g'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'an empty macro category warns first and Volver keeps the wizard open',
    (tester) async {
      _phoneSize(tester);
      final fats = foodDatabase
          .where((food) => food.category == FoodCategory.fat)
          .map((food) => food.name)
          .toSet();
      SharedPreferences.setMockInitialValues({
        'saved_diet': jsonEncode({
          'schemaVersion': 2,
          'config': _savedConfig(disliked: fats).toJson(),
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
      List<DietDay>? captured;
      await tester.pumpWidget(
        _app(NutritionFlowScreen(onDietChanged: (diet) => captured = diet)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preferencias'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Descartar plan'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      captured = null;
      for (var step = 0; step < 5; step++) {
        await tester.tap(find.text('Continuar'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Generar Dieta'));
      await tester.pumpAndSettle();
      expect(find.text('Categorías sin alimentos'), findsOneWidget);
      expect(find.text('Grasas'), findsOneWidget);
      expect(find.text('Proteínas'), findsNothing);
      expect(find.text('Generar igualmente'), findsOneWidget);
      await tester.tap(find.text('Volver'));
      await tester.pumpAndSettle();
      expect(find.text('Categorías sin alimentos'), findsNothing);
      expect(find.text('Faltan platos compatibles'), findsNothing);
      expect(find.text('Configura tu plan'), findsOneWidget);
      expect(captured, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  for (final language in ['es', 'en']) {
    testWidgets(
      '$language: recipe details and ingredient shopping list fit a small phone',
      (tester) async {
        _phoneSize(tester, width: 360);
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
          _app(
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
          _app(StepShoppingList(dietDays: plan), language: language),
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

    testWidgets('$language: scales only the cooking quantities', (tester) async {
      _phoneSize(tester, width: 360);
      final recipe = recipeById['macarrones_bolonesa']!;
      final dish = MealItem.fromRecipe(recipe, 1.25);
      final plan = [
        DietDay(
          dayNumber: 1,
          meals: [
            Meal(name: 'Almuerzo', items: [dish]),
          ],
        ),
      ];
      await tester.pumpWidget(
        _app(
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
      await tester.tap(
        find.text(
          language == 'es'
              ? 'Ingredientes y preparación'
              : 'Ingredients and preparation',
        ),
      );
      await tester.pumpAndSettle();

      final originalCalories = find.text('${dish.calories} kcal');
      final cookingAmount = find.byType(DropdownButton<int>);
      final originalGrams = find.text('150 g');
      final scaledGrams = find.text('300 g');
      final doubled = language == 'es'
          ? '2× la cantidad del plan'
          : '2× planned amount';
      final planned = language == 'es'
          ? '1× la cantidad del plan'
          : '1× planned amount';

      expect(originalGrams, findsOneWidget);
      expect(originalCalories, findsWidgets);
      final calorieLabels = originalCalories.evaluate().length;
      await tester.tap(cookingAmount);
      await tester.pumpAndSettle();
      await tester.tap(find.text(doubled).last);
      await tester.pumpAndSettle();
      expect(scaledGrams, findsOneWidget);
      expect(originalGrams, findsNothing);
      expect(originalCalories, findsNWidgets(calorieLabels));

      await tester.tap(cookingAmount);
      await tester.pumpAndSettle();
      await tester.tap(find.text(planned).last);
      await tester.pumpAndSettle();
      expect(originalGrams, findsOneWidget);
      expect(scaledGrams, findsNothing);

      await tester.tap(cookingAmount);
      await tester.pumpAndSettle();
      await tester.tap(find.text(doubled).last);
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        _app(StepShoppingList(dietDays: plan), language: language),
      );
      await tester.pumpAndSettle();
      expect(originalGrams, findsOneWidget);
      expect(scaledGrams, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$language: copies one recipe with its cooking quantities', (
      tester,
    ) async {
      _phoneSize(tester, width: 360);
      final recipe = recipeById['macarrones_bolonesa']!;
      final dish = MealItem.fromRecipe(recipe, 1.25);
      final clipboardWrites = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') clipboardWrites.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        _app(
          StepDietResult(
            dietDays: [
              DietDay(
                dayNumber: 1,
                meals: [
                  Meal(name: 'Almuerzo', items: [dish]),
                  const Meal(
                    name: 'Merienda',
                    items: [MealItem('Avena', 50, 20, 10, 400)],
                  ),
                ],
              ),
            ],
            isGenerating: false,
            onRegenerate: () {},
            onNewDiet: () {},
            onGoToShoppingList: () {},
          ),
          language: language,
        ),
      );

      final spanish = language == 'es';
      await tester.tap(
        find.text(
          spanish ? 'Ingredientes y preparación' : 'Ingredients and preparation',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButton<int>));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(spanish ? '2× la cantidad del plan' : '2× planned amount').last,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(spanish ? 'Copiar receta' : 'Copy recipe'));
      await tester.pumpAndSettle();

      final expected = [
        spanish ? recipe.name : recipe.nameEn,
        '',
        '• Pasta: 500 g',
        spanish ? '• Ternera: 300 g' : '• Beef: 300 g',
        spanish ? '• Tomate: 375 g' : '• Tomato: 375 g',
        spanish ? '• Cebolla: 100 g' : '• Onion: 100 g',
        spanish ? '• Zanahoria: 100 g' : '• Carrot: 100 g',
        spanish ? '• Aceite de oliva: 20 g' : '• Olive oil: 20 g',
        '',
        spanish
            ? 'Pesos cocidos o listos para comer; avena en seco. Los macros son aproximados.'
            : 'Cooked or ready-to-eat weights; oats are weighed dry. Macros are approximate.',
        '',
        spanish ? recipe.preparation : recipe.preparationEn,
      ].join('\n');
      expect(clipboardWrites.single.arguments, {'text': expected});
      expect(
        find.text(spanish ? 'Receta copiada' : 'Recipe copied'),
        findsOneWidget,
      );
    });
  }

  testWidgets(
    'day selection resets when a shorter plan replaces the current one',
    (tester) async {
      _phoneSize(tester);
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
      Widget result(List<DietDay> days) => _app(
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
      expect(find.text('Resumen del plan'), findsNothing);
    },
  );
}

Widget _app(Widget child, {String language = 'es'}) => MaterialApp(
  theme: ThemeData.dark(),
  locale: Locale(language),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void _phoneSize(WidgetTester tester, {double width = 420}) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

MealPlanConfig _savedConfig({Set<String> disliked = const {}}) =>
    MealPlanConfig(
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

final _savedDays = const [
  DietDay(
    dayNumber: 1,
    meals: [
      Meal(name: 'Desayuno', items: [MealItem('Avena', 187, 83, 22, 1234)]),
    ],
  ),
  DietDay(
    dayNumber: 2,
    meals: [
      Meal(name: 'Desayuno', items: [MealItem('Avena', 208, 96, 31, 1379)]),
    ],
  ),
].map((day) => day.toJson()).toList();

Future<SharedPreferences> _openPlanWithCheckedShopping(
  WidgetTester tester,
  String language,
) async {
  SharedPreferences.setMockInitialValues({'saved_diet': jsonEncode(_savedDays)});
  await tester.binding.setSurfaceSize(const Size(800, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const MainShell(),
    ),
  );
  await tester.pumpAndSettle();

  final l10n = AppLocalizations.of(tester.element(find.byType(MainShell)))!;
  await tester.tap(find.text(l10n.tabShopping));
  await tester.pumpAndSettle();
  await tester.tap(find.text(language == 'en' ? 'Oats' : 'Avena'));
  await tester.pumpAndSettle();
  expect(find.text(l10n.purchasedProgress(1, 1)), findsOneWidget);

  await tester.tap(find.text(l10n.tabNutrition));
  await tester.pumpAndSettle();
  final prefs = await SharedPreferences.getInstance();
  expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), isNotNull);
  return prefs;
}

Future<void> _openSavedPlan(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NutritionFlowScreen(),
    ),
  );
  await tester.pumpAndSettle();
}
