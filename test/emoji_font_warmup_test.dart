import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/screens/nutrition/nutrition_flow_screen.dart';
import 'package:gym_app/widgets/emoji_font_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/catalog_test_support.dart';

final _emoji = RegExp(
  '[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{2B06}\u{2194}-\u{21FF}\u{23E9}-\u{23FA}]',
  unicode: true,
);

const _adNotice = 'Se mostrará un anuncio breve al regenerar o al volver al paso 1';

Future<void> _generatePlan(WidgetTester tester) async {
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
  for (var i = 0; i < 5; i++) {
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Generar Dieta'));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

void main() {
  useTestCatalog();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('Every emoji in lib/ is warmed up on the web', () {
    final warmed = appEmojis.runes.toSet();
    final missing = <String>{};
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      for (final match in _emoji.allMatches(file.readAsStringSync())) {
        if (!warmed.contains(match.group(0)!.runes.single)) {
          missing.add('${match.group(0)} (${file.path})');
        }
      }
    }
    expect(missing, isEmpty, reason: 'Add these emoji to appEmojis');
  });

  testWidgets('Warmup lays out the emoji without showing them', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: EmojiFontWarmup(enabled: true),
    ));
    expect(find.text(appEmojis, skipOffstage: false), findsOneWidget);
    expect(find.text(appEmojis), findsNothing);
  });

  testWidgets('Warmup does nothing outside the web', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: EmojiFontWarmup(),
    ));
    expect(find.text(appEmojis, skipOffstage: false), findsNothing);
  });

  testWidgets('Diet screen shows the ad notice on Android', (tester) async {
    await _generatePlan(tester);
    expect(find.text(_adNotice), findsOneWidget);
  });

  testWidgets('Diet screen hides the ad notice without ads', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    try {
      await _generatePlan(tester);
      expect(find.text(_adNotice), findsNothing);
      expect(find.text('Regenerar'), findsOneWidget);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
