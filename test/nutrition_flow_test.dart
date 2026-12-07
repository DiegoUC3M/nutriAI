import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_allergies.dart';
import 'package:gym_app/screens/nutrition/steps/step_diet_result.dart';
import 'package:gym_app/screens/nutrition/steps/step_disliked.dart';
import 'package:gym_app/screens/nutrition/steps/step_favorites.dart';
import 'package:gym_app/screens/nutrition/steps/step_shopping_list.dart';
import 'package:gym_app/utils/meal_planner.dart';
import 'package:gym_app/widgets/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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
            '• Chicken grilled (150g)\n• Rice (80g)',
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

    testWidgets('Confirming clears the plan and Shopping tab', (tester) async {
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
      expect(find.byType(StepShoppingList), findsNothing);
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
    expect(find.text('Generando tu dieta con IA...'), findsOneWidget);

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
          final savedDiet = (decoded['diet'] as List)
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
}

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
