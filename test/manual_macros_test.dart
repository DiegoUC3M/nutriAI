import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_macros_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();
  testWidgets('Switching to manual clamps the stored automatic macros', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionFlowScreen(),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }

    final macros = find.byType(StepMacrosConfig);
    await tester.enterText(find.byType(TextFormField).at(1), '220');
    await tester.pumpAndSettle();
    expect(tester.widget<StepMacrosConfig>(macros).protein, greaterThan(350));

    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();
    expect(tester.widget<StepMacrosConfig>(macros).protein, 350);
    expect(tester.takeException(), isNull);
  });

  for (final (language, next, dialogTitle, rangeError, cancel, confirm) in [
    (
      'en',
      'Continue',
      'Exact target: Proteins',
      'Enter a whole number from 50 to 350.',
      'Cancel',
      'OK',
    ),
    (
      'es',
      'Continuar',
      'Objetivo exacto: Proteínas',
      'Introduce un número entero entre 50 y 350.',
      'Cancelar',
      'ACEPTAR',
    ),
  ]) {
    testWidgets('Manual macros accept exact targets ($language)', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(800, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NutritionFlowScreen(),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text(next));
        await tester.pumpAndSettle();
      }

      final editTarget = find.byTooltip(dialogTitle);
      expect(editTarget, findsNothing);
      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();

      final proteinSlider = find.byType(Slider).first;
      final carbsSlider = find.byType(Slider).at(1);
      final fatSlider = find.byType(Slider).at(2);
      final originalProtein = tester.widget<Slider>(proteinSlider).value;
      final originalCarbs = tester.widget<Slider>(carbsSlider).value;
      final originalFat = tester.widget<Slider>(fatSlider).value;
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      );

      await tester.tap(editTarget);
      await tester.pumpAndSettle();
      expect(find.text(dialogTitle), findsOneWidget);
      expect(find.text(originalProtein.round().toString()), findsOneWidget);

      await tester.enterText(field, '351');
      await tester.tap(find.text(confirm));
      await tester.pumpAndSettle();
      expect(find.text(rangeError), findsOneWidget);
      expect(tester.widget<Slider>(proteinSlider).value, originalProtein);

      await tester.enterText(field, '173');
      await tester.tap(find.text(cancel));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.widget<Slider>(proteinSlider).value, originalProtein);

      await tester.tap(editTarget);
      await tester.pumpAndSettle();
      await tester.enterText(field, '173');
      await tester.tap(find.text(confirm));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.widget<Slider>(proteinSlider).value, 173);
      expect(tester.widget<Slider>(carbsSlider).value, originalCarbs);
      expect(tester.widget<Slider>(fatSlider).value, originalFat);
      expect(find.text('173 g'), findsOneWidget);
      final totalCalories = (173 * 4 + originalCarbs * 4 + originalFat * 9)
          .round();
      expect(find.text('$totalCalories kcal'), findsOneWidget);
    });
  }
}
