import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/data/catalog_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Exercise the real bundled SQL catalog through SQLite in all existing tests.
void useTestCatalog() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    await catalogRepository.initialize(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDownAll(catalogRepository.close);
}
