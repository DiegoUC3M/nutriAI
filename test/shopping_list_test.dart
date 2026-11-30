import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_shopping_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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

    Widget shoppingList(List<DietDay> diet) => MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StepShoppingList(key: UniqueKey(), dietDays: diet),
      ),
    );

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
      expect(find.text('0 / 2 comprados'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(StepShoppingList.checkedItemsPrefsKey), isNull);
    });

    for (final (language, button, eggs, feedback, expected) in [
      (
        'es',
        'Copiar lista de la compra',
        'Huevos',
        'Lista de la compra copiada',
        'Lista de la compra\n\n🥩 Proteínas\n• Huevos — 5 unidades\n\n'
            '🌾 Carbohidratos\n• Arroz — 80 g',
      ),
      (
        'en',
        'Copy shopping list',
        'Eggs',
        'Shopping list copied',
        'Shopping List\n\n🥩 Proteins\n• Eggs — 5 units\n\n'
            '🌾 Carbohydrates\n• Rice — 80 g',
      ),
    ]) {
      testWidgets('copies the full localized shopping list ($language)', (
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
        await tester.tap(find.text(button));
        await tester.pumpAndSettle();

        expect(calls.single.arguments, {'text': expected});
        expect(find.text(feedback), findsOneWidget);
        expect(find.byIcon(Icons.check), findsOneWidget);
      });
    }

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
