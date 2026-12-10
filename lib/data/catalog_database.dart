import 'package:sqflite_common/sqlite_api.dart';

import 'sql_script.dart';

typedef SqlAssetLoader = Future<String> Function(String path);

class CatalogMigration {
  final int version;
  final List<String> assets;
  const CatalogMigration(this.version, this.assets);
}

/// Append migrations for released catalog/schema changes. Never overwrite a
/// previously shipped migration or reseed an existing database on every launch.
const catalogMigrations = [
  // 1.0.7: schema and initial catalog.
  CatalogMigration(1, [
    'assets/database/migrations/001_schema.sql',
    'assets/database/seed/foods.sql',
    'assets/database/seed/recipes.sql',
  ]),
  // 1.0.8: master's rice cakes and soy drink, and dishes that use them.
  CatalogMigration(2, ['assets/database/migrations/002_master_foods.sql']),
];

Future<Database> openCatalogDatabase({
  required DatabaseFactory factory,
  required String path,
  required SqlAssetLoader loadSql,
  List<CatalogMigration> migrations = catalogMigrations,
}) async {
  if (migrations.isEmpty ||
      migrations.indexed.any((m) => m.$2.version != m.$1 + 1)) {
    throw ArgumentError('Catalog migrations must be numbered from 1 in order');
  }

  Future<void> migrate(Database db, int from, int to) async {
    // onCreate/onUpgrade are already transactional. Any failed script rolls
    // back the entire upgrade, including SQLite's user_version.
    for (final migration in migrations) {
      if (migration.version <= from || migration.version > to) continue;
      final batch = db.batch();
      for (final asset in migration.assets) {
        for (final statement in splitSqlStatements(await loadSql(asset))) {
          batch.execute(statement);
        }
      }
      await batch.commit(noResult: true);
    }
    final violations = await db.rawQuery('PRAGMA foreign_key_check');
    if (violations.isNotEmpty) {
      throw StateError(
        'Catalog migration left invalid ingredient relationships',
      );
    }
  }

  return factory.openDatabase(
    path,
    options: OpenDatabaseOptions(
      version: migrations.last.version,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) => migrate(db, 0, version),
      onUpgrade: migrate,
      onDowngrade: (db, from, to) => throw StateError(
        'Catalog version $from is newer than supported version $to',
      ),
    ),
  );
}
