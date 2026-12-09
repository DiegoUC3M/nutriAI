# NutriAI

App Flutter para generar menús de platos y su lista de ingredientes sin conexión.

## Catálogo SQLite local

El catálogo contiene 104 alimentos y 42 recetas. Los datos se mantienen en SQL,
se incluyen como assets de la app y se instalan en `nutrition_catalog.db` en el
primer arranque. No se descargan de un servidor.

- [Esquema](assets/database/migrations/001_schema.sql): tablas, claves foráneas,
  restricciones e índices.
- [Alimentos y alérgenos](assets/database/seed/foods.sql): nutrientes y cantidades
  de referencia, separados del código Dart.
- [Platos e ingredientes](assets/database/seed/recipes.sql): cada bloque contiene
  el plato, preparación en español/inglés, tipos de comida y gramos por ingrediente.

Las relaciones son `foods` → `food_allergens` → `allergens` y
`recipes` → `recipe_ingredients` → `foods`, además de `recipe_meal_types`.
El repositorio consulta SQLite al abrir y carga modelos inmutables en memoria
para que el optimizador de raciones no haga consultas en cada iteración.
`food_database.dart` y `recipe_database.dart` son accesos a esos modelos; ya no
contienen el catálogo.

Android, iOS y macOS utilizan sqflite; Windows/Linux utilizan su implementación
FFI. En web se usa SQLite/WASM con persistencia en IndexedDB, mediante el soporte
experimental de [sqflite_common_ffi_web](https://pub.dev/packages/sqflite_common_ffi_web).
`web/sqlite3.wasm` y `web/sqflite_sw.js` se incluyen en el repositorio para servirlos
con la aplicación, sin depender de una CDN. Si cambia la versión de sqlite3 o
sqflite_common_ffi_web, regenera ambos con:

```sh
dart run sqflite_common_ffi_web:setup --force
```

## Cambiar o ampliar el catálogo

Antes de publicar la versión inicial puedes editar los seeds. Para actualizar
una base ya instalada, añade un archivo SQL a `assets/database/migrations/` y
una nueva `CatalogMigration` con versión consecutiva en
`lib/data/catalog_database.dart`. Las migraciones publicadas y los IDs deben
permanecer estables. No se vuelve a ejecutar el seed en cada arranque.

Las migraciones se ejecutan dentro de una transacción: si falla un script,
se revierten sus cambios. Una app antigua no degrada ni borra una base más nueva.
Los scripts admiten DDL/DML, comentarios y textos con comillas o punto y coma;
no deben incluir transacciones explícitas ni cuerpos de triggers.

Ejemplo para consultar un plato en un visor SQLite:

```sql
SELECT r.name AS plato, f.name AS alimento, i.grams
FROM recipes r
JOIN recipe_ingredients i ON i.recipe_id = r.id
JOIN foods f ON f.id = i.food_id
WHERE r.id = 'macarrones_bolonesa'
ORDER BY i.position;
```

El planificador conserva recetas completas, filtra alergias y alimentos
excluidos, y busca aproximarse a los macros ajustando raciones dentro de límites.
Los pesos usan los valores nutricionales existentes: cocidos/listos para comer
y avena en seco; no se convierten automáticamente a pesos de compra en crudo.

Los menús y preferencias guardados continúan en SharedPreferences, con sus
cantidades y macros originales. Esta migración del catálogo no los modifica.

```sh
flutter gen-l10n
flutter analyze
flutter test
flutter build apk --debug
flutter build web
```
