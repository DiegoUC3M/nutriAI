import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/catalog_database.dart';
import 'package:gym_app/data/catalog_repository.dart';
import 'package:gym_app/data/sql_script.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late Directory temporary;
  late String path;
  Database? database;

  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('nutriai-sql-test-');
    path = '${temporary.path}/catalog.db';
  });
  tearDown(() async {
    await database?.close();
    database = null;
    await temporary.delete(recursive: true);
  });

  Future<Database> open({
    List<CatalogMigration> migrations = catalogMigrations,
    SqlAssetLoader? loadSql,
  }) => openCatalogDatabase(
    factory: databaseFactoryFfi,
    path: path,
    loadSql: loadSql ?? rootBundle.loadString,
    migrations: migrations,
  );

  test(
    'fresh database seeds all foods, dishes, ingredients and allergens',
    () async {
      database = await open();
      expect(await database!.getVersion(), 1);
      expect(await database!.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      final catalog = await readCatalog(database!);
      expect(catalog.foods, hasLength(104));
      expect(catalog.recipes, hasLength(42));
      final bolognese = catalog.recipeById['macarrones_bolonesa']!;
      expect(bolognese.ingredients.map((i) => i.food.id), [
        'pasta',
        'ternera',
        'tomate',
        'cebolla',
        'zanahoria',
        'aceite_de_oliva',
      ]);
      expect(bolognese.ingredients.first.grams, 200);
      expect(bolognese.ingredients.first.food.allergenTags, {'Gluten'});
      expect(bolognese.preparationEn, contains('minced beef'));
      expect(File(path).existsSync(), isTrue);
    },
  );

  test(
    'reopening uses persisted SQL data without running seeds again',
    () async {
      database = await open();
      await database!.update(
        'recipes',
        {'name': 'Receta editada en SQLite'},
        where: 'id = ?',
        whereArgs: ['macarrones_bolonesa'],
      );
      await database!.close();
      database = await open(
        loadSql: (_) async => throw StateError('Must not reseed'),
      );
      expect(
        (await readCatalog(database!)).recipeById['macarrones_bolonesa']!.name,
        'Receta editada en SQLite',
      );
      expect(await database!.query('foods'), hasLength(104));
      expect(await database!.query('recipes'), hasLength(42));
    },
  );

  test(
    'foreign keys and quantity constraints reject invalid relationships',
    () async {
      database = await open();
      expect(
        () => database!.insert('recipe_ingredients', {
          'recipe_id': 'macarrones_bolonesa',
          'food_id': 'missing_food',
          'grams': 10,
          'position': 99,
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => database!.insert('recipe_ingredients', {
          'recipe_id': 'missing_recipe',
          'food_id': 'pasta',
          'grams': 10,
          'position': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => database!.update('recipe_ingredients', {'grams': -1}),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        () => database!.insert('recipe_ingredients', {
          'recipe_id': 'macarrones_bolonesa',
          'food_id': 'pasta',
          'grams': 10,
          'position': 99,
        }),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test(
    'a versioned upgrade preserves existing rows and local changes',
    () async {
      database = await open();
      await database!.update(
        'recipes',
        {'name': 'Mi plato'},
        where: 'id = ?',
        whereArgs: ['macarrones_bolonesa'],
      );
      await database!.close();
      database = await open(
        migrations: [
          ...catalogMigrations,
          const CatalogMigration(2, ['v2.sql']),
        ],
        loadSql: (asset) => asset == 'v2.sql'
            ? Future.value(
                "INSERT INTO allergens (name) VALUES ('Nuevo alérgeno');",
              )
            : rootBundle.loadString(asset),
      );
      expect(await database!.getVersion(), 2);
      expect(
        (await readCatalog(database!)).recipeById['macarrones_bolonesa']!.name,
        'Mi plato',
      );
      expect(
        await database!.query(
          'allergens',
          where: 'name = ?',
          whereArgs: ['Nuevo alérgeno'],
        ),
        hasLength(1),
      );
      expect(await database!.query('recipes'), hasLength(42));
      await database!.close();
      database = null;
      await expectLater(open(), throwsStateError);
    },
  );

  test(
    'a failed upgrade rolls back both changes and database version',
    () async {
      database = await open();
      await database!.close();
      database = null;
      await expectLater(
        open(
          migrations: [
            ...catalogMigrations,
            const CatalogMigration(2, ['broken.sql']),
          ],
          loadSql: (asset) => asset == 'broken.sql'
              ? Future.value('''
        UPDATE recipes SET name = 'Should roll back';
        INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position)
        VALUES ('macarrones_bolonesa', 'missing', 1, 99);
      ''')
              : rootBundle.loadString(asset),
        ),
        throwsA(isA<DatabaseException>()),
      );
      database = await open();
      expect(await database!.getVersion(), 1);
      expect(
        (await readCatalog(database!)).recipeById['macarrones_bolonesa']!.name,
        'Macarrones a la boloñesa',
      );
      expect(await database!.rawQuery('PRAGMA foreign_key_check'), isEmpty);
    },
  );

  test(
    'SQL splitter preserves semicolons, escaped quotes and comment-like text',
    () async {
      database = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
      const script = '''
      -- ; outside a statement
      CREATE TABLE notes ("id" INTEGER PRIMARY KEY, [text] TEXT);
      /* ignore ; ' " */
      INSERT INTO notes VALUES (1, 'Chef''s recipe; -- not a comment /* either */');
      INSERT INTO notes VALUES (2, 'Two lines
of preparation; keep both'); -- trailing comment
    ''';
      final statements = splitSqlStatements(script);
      expect(statements, hasLength(3));
      for (final statement in statements) {
        await database!.execute(statement);
      }
      expect(
        (await database!.query('notes', orderBy: 'id'))[0]['text'],
        "Chef's recipe; -- not a comment /* either */",
      );
      expect(
        (await database!.query('notes', orderBy: 'id'))[1]['text'],
        'Two lines\nof preparation; keep both',
      );
      expect(
        () => splitSqlStatements("SELECT 'unterminated"),
        throwsFormatException,
      );
      expect(
        () => splitSqlStatements('/* unterminated'),
        throwsFormatException,
      );
    },
  );

  test(
    'concurrent catalog initialization is shared and failure can be retried',
    () async {
      final repository = CatalogRepository();
      addTearDown(repository.close);
      await expectLater(
        repository.initialize(
          factory: databaseFactoryFfi,
          path: path,
          loadSql: (_) async =>
              throw const FormatException('Invalid bundled SQL'),
        ),
        throwsFormatException,
      );
      var assetsRead = 0;
      Future<String> load(String path) async {
        assetsRead++;
        return rootBundle.loadString(path);
      }

      final first = repository.initialize(
        factory: databaseFactoryFfi,
        path: path,
        loadSql: load,
      );
      final second = repository.initialize(
        factory: databaseFactoryFfi,
        path: path,
        loadSql: load,
      );
      expect(identical(first, second), isTrue);
      await Future.wait([first, second]);
      expect(assetsRead, 3);
      expect(repository.catalog.recipes, hasLength(42));
    },
  );
}
