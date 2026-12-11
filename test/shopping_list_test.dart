import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/recipe_database.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_shopping_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();
  testWidgets('Shopping list converts egg weight to whole eggs', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StepShoppingList(
            dietDays: [
              DietDay(
                dayNumber: 1,
                meals: [
                  Meal(
                    name: 'Desayuno',
                    items: [MealItem('Huevos (250g)', 0, 0, 0, 0, grams: 250)],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Huevos'), findsOneWidget);
    expect(find.text('5 unidades'), findsOneWidget);
  });

  for (final (language, banana, soy) in [
    ('es', ['Plátano', '2 unidades'], ['Bebida de soja', '375 ml']),
    ('en', ['Banana', '2 units'], ['Soy drink', '375 ml']),
  ]) {
    testWidgets('recipe ingredients keep master units ($language)', (
      tester,
    ) async {
      // 1.5 servings: 150 g of banana (120 g a piece) and 375 ml of soy.
      final shake = MealItem.fromRecipe(
        recipeById['batido_soja_platano']!,
        1.5,
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StepShoppingList(
              dietDays: [
                DietDay(
                  dayNumber: 1,
                  meals: [
                    Meal(name: 'Merienda', items: [shake]),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      for (final text in [...banana, ...soy]) {
        expect(find.text(text), findsOneWidget);
      }
    });
  }

  for (final (language, singular, mixed, plural) in [
    (
      'es',
      '1 día · 1 ingrediente',
      '1 día · 2 ingredientes',
      '2 días · 2 ingredientes',
    ),
    (
      'en',
      '1 day · 1 ingredient',
      '1 day · 2 ingredients',
      '2 days · 2 ingredients',
    ),
  ]) {
    testWidgets('pluralizes day and ingredient counts ($language)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      const eggs = MealItem('Huevos (250g)', 0, 0, 0, 0, grams: 250);
      const rice = MealItem('Arroz (80g)', 0, 0, 0, 0, grams: 80);
      const eggsOnly = Meal(name: 'Desayuno', items: [eggs]);
      const eggsAndRice = Meal(name: 'Desayuno', items: [eggs, rice]);
      Widget shoppingList(List<DietDay> diet) => MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: StepShoppingList(dietDays: diet)),
      );

      await tester.pumpWidget(
        shoppingList(const [
          DietDay(dayNumber: 1, meals: [eggsOnly]),
        ]),
      );
      expect(find.text(singular), findsOneWidget);

      await tester.pumpWidget(
        shoppingList(const [
          DietDay(dayNumber: 1, meals: [eggsAndRice]),
        ]),
      );
      expect(find.text(mixed), findsOneWidget);

      await tester.pumpWidget(
        shoppingList(const [
          DietDay(dayNumber: 1, meals: [eggsOnly]),
          DietDay(dayNumber: 2, meals: [eggsAndRice]),
        ]),
      );
      expect(find.text(plural), findsOneWidget);
    });
  }

  group('Shopping list progress', () {
    const eggsDiet = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(
            name: 'Desayuno',
            items: [
              MealItem('Huevos (250g)', 0, 0, 0, 0, grams: 250),
              MealItem('Arroz (80g)', 0, 0, 0, 0, grams: 80),
            ],
          ),
        ],
      ),
    ];

    Widget shoppingList(List<DietDay> diet, {String language = 'es'}) =>
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StepShoppingList(key: UniqueKey(), dietDays: diet),
          ),
        );

    Finder uncheckDialogAction(String label) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(TextButton, label),
    );

    testWidgets('ingredients expose checkbox state and respond to the keyboard', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();

      final eggs = find.bySemanticsLabel('Huevos\n5 unidades');
      expect(
        tester.semantics.find(eggs),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.byType(TextField));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(tester.semantics.find(eggs), isSemantics(isFocused: true));

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(
        tester.semantics.find(eggs),
        isSemantics(hasCheckedState: true, isChecked: true),
      );
      expect(find.text('1 / 2 comprados'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('survives reopening the app', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      expect(find.text('0 / 2 comprados'), findsOneWidget);

      await tester.tap(find.text('Huevos'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 comprados'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 comprados'), findsOneWidget);
    });

    testWidgets('is not restored for a different diet', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huevos'));
      await tester.pumpAndSettle();

      const otherDiet = [
        DietDay(
          dayNumber: 1,
          meals: [
            Meal(
              name: 'Desayuno',
              items: [
                MealItem('Huevos (300g)', 0, 0, 0, 0, grams: 300),
                MealItem('Arroz (80g)', 0, 0, 0, 0, grams: 80),
              ],
            ),
          ],
        ),
      ];
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(shoppingList(otherDiet));
      await tester.pumpAndSettle();
      expect(find.text('0 / 2 comprados'), findsOneWidget);
    });

    testWidgets('uncheck all clears saved progress', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      expect(find.text('Desmarcar todo'), findsNothing);

      await tester.tap(find.text('Huevos'));
      await tester.tap(find.text('Arroz'));
      await tester.pumpAndSettle();
      expect(find.text('2 / 2 comprados'), findsOneWidget);

      await tester.tap(find.text('Desmarcar todo'));
      await tester.pumpAndSettle();
      expect(find.text('¿Desmarcar todos los ingredientes?'), findsOneWidget);
      await tester.tap(uncheckDialogAction('Desmarcar todo'));
      await tester.pumpAndSettle();
      expect(find.text('0 / 2 comprados'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), isNull);
    });

    testWidgets('cancelling uncheck all preserves saved progress', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(shoppingList(eggsDiet, language: 'en'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eggs'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(StepShoppingList.checkedItemsPrefsKey);
      expect(saved, isNotNull);

      await tester.tap(find.text('Uncheck all'));
      await tester.pumpAndSettle();
      expect(find.text('Uncheck all items?'), findsOneWidget);
      await tester.tap(uncheckDialogAction('Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('1 / 2 purchased'), findsOneWidget);
      expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), saved);
    });

    testWidgets('pending filter hides purchased items without clearing them', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();

      final filter = find.widgetWithText(FilterChip, 'Mostrar solo lo que falta');
      final eggs = find.text('Huevos');
      final rice = find.text('Arroz');
      final proteinCategory = find.text('🥩 Proteínas');
      final allPurchased = find.text('Ya has comprado todo lo de la lista.');

      expect(tester.widget<FilterChip>(filter).selected, isFalse);
      expect(eggs, findsOneWidget);
      expect(rice, findsOneWidget);
      await tester.tap(eggs);
      await tester.pumpAndSettle();
      expect(eggs, findsOneWidget);

      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(filter).selected, isTrue);
      expect(eggs, findsNothing);
      expect(proteinCategory, findsNothing);
      expect(rice, findsOneWidget);
      expect(find.text('1 / 2 comprados'), findsOneWidget);
      expect(allPurchased, findsNothing);

      await tester.tap(rice);
      await tester.pumpAndSettle();
      expect(rice, findsNothing);
      expect(allPurchased, findsOneWidget);
      expect(find.text('2 / 2 comprados'), findsOneWidget);

      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(eggs, findsOneWidget);
      expect(rice, findsOneWidget);
      expect(allPurchased, findsNothing);
      expect(find.text('2 / 2 comprados'), findsOneWidget);

      await tester.tap(filter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desmarcar todo'));
      await tester.pumpAndSettle();
      await tester.tap(uncheckDialogAction('Desmarcar todo'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilterChip>(filter).selected, isTrue);
      expect(eggs, findsOneWidget);
      expect(rice, findsOneWidget);
      expect(find.text('0 / 2 comprados'), findsOneWidget);
    });

    for (final (language, label, clear, query, tuna, noResults) in [
      (
        'es',
        'Buscar ingredientes',
        'Borrar búsqueda de ingredientes',
        '  ATUN ',
        'Atún',
        'No se encontraron ingredientes.',
      ),
      (
        'en',
        'Search ingredients',
        'Clear ingredient search',
        '  TÚNA ',
        'Tuna',
        'No matching ingredients.',
      ),
    ]) {
      testWidgets('searches localized ingredient names ($language)', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(420, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(
              body: StepShoppingList(
                dietDays: [
                  DietDay(
                    dayNumber: 1,
                    meals: [
                      Meal(
                        name: 'Comida',
                        items: [
                          MealItem('Atún (100g)', 0, 0, 0, 0, grams: 100),
                          MealItem('Arroz (80g)', 0, 0, 0, 0, grams: 80),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final search = find.widgetWithText(TextField, label);
        final rice = find.text(language == 'es' ? 'Arroz' : 'Rice');
        expect(rice, findsOneWidget);
        await tester.enterText(search, query);
        await tester.pumpAndSettle();
        expect(find.text(tuna), findsOneWidget);
        expect(rice, findsNothing);

        await tester.enterText(search, 'zzzz');
        await tester.pumpAndSettle();
        expect(find.text(tuna), findsNothing);
        expect(find.text(noResults), findsOneWidget);

        await tester.tap(find.byTooltip(clear));
        await tester.pumpAndSettle();
        expect(find.text(noResults), findsNothing);
        expect(find.text(tuna), findsOneWidget);
        expect(rice, findsOneWidget);
      });
    }

    testWidgets('search combines with pending without changing progress', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(420, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();

      final eggs = find.text('Huevos');
      final rice = find.text('Arroz');
      final search = find.byType(TextField);
      final filter = find.widgetWithText(FilterChip, 'Mostrar solo lo que falta');
      final progress = find.text('1 / 2 comprados');
      await tester.tap(eggs);
      await tester.pumpAndSettle();
      await tester.enterText(search, 'hue');
      await tester.pumpAndSettle();
      expect(eggs, findsOneWidget);
      expect(rice, findsNothing);

      await tester.tap(filter);
      await tester.pumpAndSettle();
      expect(eggs, findsNothing);
      expect(rice, findsNothing);
      expect(progress, findsOneWidget);
      expect(find.text('No se encontraron ingredientes.'), findsOneWidget);

      await tester.enterText(search, 'arr');
      await tester.pumpAndSettle();
      expect(rice, findsOneWidget);
      expect(progress, findsOneWidget);
    });

    for (final (language, button, eggs, filter, feedback, expected) in [
      (
        'es',
        'Copiar lista de la compra',
        'Huevos',
        'Mostrar solo lo que falta',
        'Lista de la compra copiada',
        'Lista de la compra\n\n🥩 Proteínas\n• Huevos — 5 unidades\n\n'
            '🌾 Carbohidratos\n• Arroz — 80 g',
      ),
      (
        'en',
        'Copy shopping list',
        'Eggs',
        'Show only items left to buy',
        'Shopping list copied',
        'Shopping List\n\n🥩 Proteins\n• Eggs — 5 units\n\n'
            '🌾 Carbohydrates\n• Rice — 80 g',
      ),
    ]) {
      testWidgets('copies the full list even when filtered ($language)', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final messenger = tester.binding.defaultBinaryMessenger;
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') calls.add(call);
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
            home: const Scaffold(body: StepShoppingList(dietDays: eggsDiet)),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(eggs));
        await tester.pumpAndSettle();
        await tester.tap(find.text(filter));
        await tester.pumpAndSettle();
        expect(find.text(eggs), findsNothing);
        await tester.enterText(find.byType(TextField), 'zzzz');
        await tester.pumpAndSettle();
        expect(find.text(language == 'es' ? 'Arroz' : 'Rice'), findsNothing);
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(calls.single.arguments, {'text': expected});
        expect(find.text(feedback), findsOneWidget);
      });
    }

    for (final (language, button, eggs, rice, feedback, expected, allChecked) in [
      (
        'es',
        'Copiar lo que falta',
        'Huevos',
        'Arroz',
        'Se ha copiado lo que falta',
        'Lista de la compra\n\n🌾 Carbohidratos\n• Arroz — 80 g',
        '2 / 2 comprados',
      ),
      (
        'en',
        'Copy remaining items',
        'Eggs',
        'Rice',
        'Remaining items copied',
        'Shopping List\n\n🌾 Carbohydrates\n• Rice — 80 g',
        '2 / 2 purchased',
      ),
    ]) {
      testWidgets('copies only remaining items regardless of search ($language)', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final messenger = tester.binding.defaultBinaryMessenger;
        final calls = <MethodCall>[];
        messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') calls.add(call);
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
            home: const Scaffold(body: StepShoppingList(dietDays: eggsDiet)),
          ),
        );
        await tester.pumpAndSettle();
        final copyRemaining = find.text(button);
        expect(copyRemaining, findsNothing);

        await tester.tap(find.text(eggs));
        await tester.pumpAndSettle();
        final search = find.byType(TextField);
        await tester.enterText(search, 'zzzz');
        await tester.pumpAndSettle();
        expect(find.text(rice), findsNothing);
        await tester.tap(copyRemaining);
        await tester.pumpAndSettle();

        expect(calls.single.arguments, {'text': expected});
        expect(find.text(feedback), findsOneWidget);

        tester
            .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
            .removeCurrentSnackBar();
        await tester.enterText(search, '');
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pumpAndSettle();
        await tester.tap(find.text(rice).hitTestable());
        await tester.pumpAndSettle();
        expect(find.text(allChecked), findsOneWidget);
        expect(copyRemaining, findsNothing);
      });
    }

    testWidgets('reports clipboard errors when copying remaining items', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'unavailable');
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Huevos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copiar lo que falta'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo copiar la lista de la compra'), findsOneWidget);
      expect(find.text('Se ha copiado lo que falta'), findsNothing);
    });

    testWidgets('reports clipboard errors', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          throw PlatformException(code: 'unavailable');
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(shoppingList(eggsDiet));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copiar lista de la compra'));
      await tester.pumpAndSettle();

      expect(find.text('No se pudo copiar la lista de la compra'), findsOneWidget);
    });
  });
}
