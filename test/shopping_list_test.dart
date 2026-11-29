import 'package:flutter/material.dart';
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
  });
}
