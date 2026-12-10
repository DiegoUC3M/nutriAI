import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/main.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

void main() {
  useTestCatalog();

  testWidgets('App launches into nutrition', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    // Ads use a custom request codec. Return a success envelope without
    // decoding the SDK-specific payload or accessing the real ad service.
    const adsChannel = 'plugins.flutter.io/google_mobile_ads';
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      adsChannel,
      (_) async => const StandardMethodCodec().encodeSuccessEnvelope(null),
    );
    addTearDown(() => messenger.setMockMessageHandler(adsChannel, null));

    await tester.pumpWidget(const MyApp(showOnboarding: false));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigationBar), findsOneWidget);
    expect(find.byType(NutritionFlowScreen), findsOneWidget);
    expect(find.text('NUTRICIÓN'), findsOneWidget);
  });
}
