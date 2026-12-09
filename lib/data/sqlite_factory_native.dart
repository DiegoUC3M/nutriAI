import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<({DatabaseFactory factory, String path})>
catalogDatabaseLocation() async {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return (
      factory: databaseFactoryFfi,
      path: p.join(directory.path, 'nutrition_catalog.db'),
    );
  }
  final factory = databaseFactorySqflitePlugin;
  return (
    factory: factory,
    path: p.join(await factory.getDatabasesPath(), 'nutrition_catalog.db'),
  );
}
