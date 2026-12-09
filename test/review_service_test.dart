import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/services/review_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

class _FakeStore {
  bool available = true;
  int checks = 0;
  int requests = 0;

  ReviewService service({bool supported = true}) => ReviewService(
        isAvailable: () async {
          checks++;
          return available;
        },
        requestReview: () async => requests++,
        isSupported: () => supported,
        requestDelay: Duration.zero,
      );
}

void main() {
  useTestCatalog();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('asks for a review once, after the second plan', () async {
    final store = _FakeStore();
    final reviews = store.service();

    expect(await reviews.onPlanGenerated(), isFalse);
    expect(store.requests, 0);
    expect(await reviews.onPlanGenerated(), isTrue);
    expect(store.requests, 1);

    for (var i = 0; i < 3; i++) {
      expect(await reviews.onPlanGenerated(), isFalse);
    }
    expect(store.requests, 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(ReviewService.reviewRequestedKey), isTrue);
    expect(prefs.getInt(ReviewService.plansGeneratedKey), 2);
  });

  test('remembers the request across app restarts', () async {
    SharedPreferences.setMockInitialValues({
      ReviewService.plansGeneratedKey: 1,
    });
    final store = _FakeStore();

    expect(await store.service().onPlanGenerated(), isTrue);
    expect(await store.service().onPlanGenerated(), isFalse);
    expect(store.requests, 1);
  });

  test('never asks outside the Android app', () async {
    final store = _FakeStore();
    final reviews = store.service(supported: false);

    for (var i = 0; i < 3; i++) {
      expect(await reviews.onPlanGenerated(), isFalse);
    }
    expect(store.checks, 0);
    expect(store.requests, 0);
  });

  test('retries on a later plan when Google Play is not available', () async {
    final store = _FakeStore()..available = false;
    final reviews = store.service();

    await reviews.onPlanGenerated();
    expect(await reviews.onPlanGenerated(), isFalse);
    expect(store.requests, 0);

    store.available = true;
    expect(await reviews.onPlanGenerated(), isTrue);
    expect(store.requests, 1);
  });

  test('a failing store does not break plan generation', () async {
    final reviews = ReviewService(
      isAvailable: () async => throw Exception('no Play Store'),
      requestReview: () async {},
      isSupported: () => true,
      requestDelay: Duration.zero,
    );

    await reviews.onPlanGenerated();
    expect(await reviews.onPlanGenerated(), isFalse);
  });

  testWidgets('the nutrition flow asks after the second generated plan', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = _FakeStore();
    final previous = ReviewService.instance;
    ReviewService.instance = store.service();
    addTearDown(() => ReviewService.instance = previous);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NutritionFlowScreen(),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Generar Dieta'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(store.requests, 0);

    await tester.tap(find.text('Regenerar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(store.requests, 1);
  });
}
