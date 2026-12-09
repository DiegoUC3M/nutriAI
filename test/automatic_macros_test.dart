import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/screens/nutrition/steps/step_days_selection.dart';
import 'package:gym_app/screens/nutrition/steps/step_macros_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();
  for (final language in ['en', 'es']) {
    testWidgets('Automatic macros require valid measurements ($language)', (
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
      await tester.pumpAndSettle();

      final english = language == 'en';
      final continueLabel = english ? 'Continue' : 'Continuar';
      final continueButton = find.widgetWithText(ElevatedButton, continueLabel);
      for (var i = 0; i < 3; i++) {
        await tester.tap(continueButton);
        await tester.pumpAndSettle();
      }
      bool canContinue() =>
          tester.widget<ElevatedButton>(continueButton).onPressed != null;

      final preview = find.text(
        english ? 'YOUR CALCULATED PLAN' : 'TU PLAN CALCULADO',
      );
      final ageError = find.text(english ? 'Enter 1–119.' : 'Introduce 1–119.');
      final measurementError = find.text(
        english ? 'Enter a positive number.' : 'Introduce un número positivo.',
      );
      final fields = find.byType(TextFormField);

      Future<void> enter(int index, String value) async {
        await tester.ensureVisible(fields.at(index));
        await tester.enterText(fields.at(index), value);
        await tester.pumpAndSettle();
      }

      expect(canContinue(), isTrue);
      expect(preview, findsOneWidget);

      await enter(0, '');
      expect(ageError, findsOneWidget);
      expect(preview, findsNothing);
      expect(canContinue(), isFalse);
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
      expect(find.byType(StepMacrosConfig), findsOneWidget);
      expect(find.byType(StepDaysSelection), findsNothing);

      await enter(0, '120');
      expect(ageError, findsOneWidget);
      await enter(1, 'Infinity');
      await enter(2, '0');
      expect(measurementError, findsNWidgets(2));
      await enter(0, '30');
      await enter(1, english ? '82.5' : '70,5');
      expect(ageError, findsNothing);
      expect(measurementError, findsOneWidget);
      expect(canContinue(), isFalse);

      final manual = find.text('Manual');
      await tester.ensureVisible(manual);
      await tester.tap(manual);
      await tester.pumpAndSettle();
      expect(canContinue(), isTrue);
      final automatic = find.text(english ? 'Automatic' : 'Automático');
      await tester.tap(automatic);
      await tester.pumpAndSettle();
      expect(measurementError, findsOneWidget);
      expect(canContinue(), isFalse);

      await enter(2, english ? '180' : '180,5');
      expect(measurementError, findsNothing);
      expect(preview, findsOneWidget);
      expect(canContinue(), isTrue);
      expect(
        tester.widget<StepMacrosConfig>(find.byType(StepMacrosConfig)).protein,
        english ? 149 : 127,
      );
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
      expect(find.byType(StepDaysSelection), findsOneWidget);
    });
  }
}
