import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/l10n/translations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_diet_result.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();
  group('Meal item names in English', () {
    const en = Locale('en');
    const es = Locale('es');

    test('put the cooking method before the food', () {
      expect(trMealItem('Bacalao a la parrilla (85g)', en), 'Barbecued cod (85g)');
      expect(trMealItem('Remolacha al horno (250g)', en), 'Baked beetroot (250g)');
      expect(trMealItem('Pollo a la plancha (150g)', en), 'Grilled chicken (150g)');
      expect(trMealItem('Espinacas salteado (100g)', en), 'Sautéed spinach (100g)');
      expect(
        trMealItem('Pechuga de pato al vapor (150g)', en),
        'Steamed duck breast (150g)',
      );
    });

    test('leave items without a cooking method unchanged', () {
      expect(trMealItem('Arroz (80g)', en), 'Rice (80g)');
    });

    test('keep Spanish names as they are', () {
      expect(
        trMealItem('Bacalao a la parrilla (85g)', es),
        'Bacalao a la parrilla (85g)',
      );
    });
  });

  group('Fat abbreviation on meal cards', () {
    const days = [
      DietDay(
        dayNumber: 1,
        meals: [
          Meal(
            name: 'Almuerzo',
            items: [MealItem('Bacalao a la parrilla (85g)', 1, 15, 9, 120)],
          ),
        ],
      ),
    ];

    for (final (language, fat, otherFat, dish) in [
      ('en', 'F', 'G', 'Barbecued cod (85g)'),
      ('es', 'G', 'F', 'Bacalao a la parrilla (85g)'),
    ]) {
      testWidgets('uses $fat in $language', (tester) async {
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

        expect(find.text(dish), findsOneWidget);
        expect(find.text('P:15 C:1 $fat:9'), findsOneWidget);
        expect(find.text('$fat: 9g'), findsOneWidget);
        expect(find.text('$otherFat: 9g'), findsNothing);
      });
    }
  });
}
