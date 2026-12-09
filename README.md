# NutriAI

NutriAI generates meal plans and shopping lists from your food preferences,
allergies, and nutrition goals. The app supports English and Spanish. Meal
planning runs on the device and does not require a server or API key.

## Set up

Install [Flutter 3.47.9 (stable)](https://docs.flutter.dev/install/archive),
which includes Dart 3.13.7, and add Flutter to your PATH.

```sh
flutter --version
flutter doctor
flutter pub get --enforce-lockfile
```

## Run or build for web

Install Chrome, then run:

```sh
flutter run -d chrome
flutter build web --no-pub
```

The web build is generated in `build/web/`. Ads are disabled on web.

## Run or build for Android

Install JDK 17 and the [Flutter Android toolchain](https://docs.flutter.dev/platform-integration/android/setup),
including Android SDK Platform 36. Use a connected device or start an Android
emulator.

```sh
flutter doctor --android-licenses
flutter devices
flutter run -d emulator-5554
flutter build apk --release --no-pub
```

Replace `emulator-5554` with the device ID shown by `flutter devices`. The APK
is generated at `build/app/outputs/flutter-apk/app-release.apk`. Without local
release signing configuration, it uses the debug key and is not a store release.

## Checks

```sh
flutter analyze --no-pub
flutter test --no-pub
flutter build web --no-pub
```

GitHub Actions runs these checks on pushes and pull requests. The separate
APK workflow builds and uploads an Android APK on pushes.

## Local SQLite catalog

The catalog has 104 foods and 42 recipes. The data lives in SQL files that ship
as app assets and are installed into `nutrition_catalog.db` on first launch.
Nothing is downloaded from a server.

- [Schema](assets/database/migrations/001_schema.sql): tables, foreign keys,
  constraints and indexes.
- [Foods and allergens](assets/database/seed/foods.sql): nutrients and
  reference amounts, kept apart from the Dart code.
- [Dishes and ingredients](assets/database/seed/recipes.sql): each block holds
  the dish, its Spanish/English preparation, meal types and grams per
  ingredient.

The relations are `foods` → `food_allergens` → `allergens` and
`recipes` → `recipe_ingredients` → `foods`, plus `recipe_meal_types`. The
repository reads SQLite once at startup and keeps immutable models in memory,
so the portion optimizer does not query the database on every iteration.
`food_database.dart` and `recipe_database.dart` give access to those models;
they no longer contain the catalog.

Android, iOS and macOS use sqflite; Windows and Linux use its FFI
implementation. The web build uses SQLite/WASM with IndexedDB persistence via
the experimental [sqflite_common_ffi_web](https://pub.dev/packages/sqflite_common_ffi_web)
support. `web/sqlite3.wasm` and `web/sqflite_sw.js` are committed so they are
served with the app without a CDN. If the sqlite3 or sqflite_common_ffi_web
version changes, regenerate both with:

```sh
dart run sqflite_common_ffi_web:setup --force
```

### Changing or extending the catalog

To update an installed database, add an SQL file to
`assets/database/migrations/` and a new `CatalogMigration` with the next
version number in `lib/data/catalog_database.dart`. Released migrations and
IDs must stay stable, and the seed never runs again on later launches.

Migrations run inside a transaction: if a script fails, its changes are
rolled back. An older app does not downgrade or delete a newer database.
Scripts may contain DDL/DML, comments, and quoted text with semicolons; they
must not contain explicit transactions or trigger bodies.

Example query for a dish in an SQLite viewer:

```sql
SELECT r.name AS dish, f.name AS food, i.grams
FROM recipes r
JOIN recipe_ingredients i ON i.recipe_id = r.id
JOIN foods f ON f.id = i.food_id
WHERE r.id = 'macarrones_bolonesa'
ORDER BY i.position;
```

The planner keeps recipes whole, filters out allergies and excluded foods, and
approaches the macro targets by adjusting servings within each recipe's
limits. Weights use the existing nutrition values: cooked or ready to eat, and
oats dry. They are not converted to raw purchase weights.

Saved meal plans and preferences stay in SharedPreferences with their original
amounts and macros; catalog migrations do not change them.
