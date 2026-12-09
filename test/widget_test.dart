import 'support/catalog_test_support.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';

void main() {
  useTestCatalog();
  testWidgets('App launches into nutrition', (tester) async {
    SharedPreferences.setMockInitialValues({});
    // Ads use a custom request codec. Return a success envelope without
    // decoding the SDK-specific payload or accessing the real ad service.
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'plugins.flutter.io/google_mobile_ads',
      (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'plugins.flutter.io/google_mobile_ads',
        null,
      ),
    );
    await tester.pumpWidget(const MyApp(showOnboarding: false));
    await tester.pumpAndSettle();
    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(NutritionFlowScreen), findsOneWidget);
  });
}
