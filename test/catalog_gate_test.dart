import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/l10n/app_localizations.dart';
import 'package:gym_app/widgets/catalog_gate.dart';

void main() {
  testWidgets('catalog startup waits for SQL and offers retry on error', (
    tester,
  ) async {
    final pending = Completer<void>();
    var attempts = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CatalogGate(
          initialize: () => attempts++ == 0 ? pending.future : Future.value(),
          child: const Scaffold(body: Text('Ready to plan meals')),
        ),
      ),
    );
    expect(find.text('Cargando el catálogo de platos...'), findsOneWidget);
    expect(find.text('Ready to plan meals'), findsNothing);
    pending.completeError(StateError('Database unavailable'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'No se ha podido abrir el catálogo local. Vuelve a intentarlo.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Ready to plan meals'), findsOneWidget);
    expect(attempts, 2);
  });
}
