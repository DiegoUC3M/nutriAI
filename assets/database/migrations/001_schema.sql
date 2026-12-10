-- Catalog schema v1. Quantities are grams for one reference serving.
-- The application enables PRAGMA foreign_keys before running migrations.
CREATE TABLE foods (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL CHECK (category IN ('protein', 'carb', 'fat', 'vegetable', 'fruit', 'dairy')),
    display_group TEXT NOT NULL CHECK (display_group IN (
        'carne', 'pescado', 'marisco', 'legumbre', 'cerealTuberculo',
        'verdura', 'fruta', 'lacteo', 'frutoSeco', 'semilla'
    )),
    protein_per_100g REAL NOT NULL CHECK (protein_per_100g >= 0),
    carbs_per_100g REAL NOT NULL CHECK (carbs_per_100g >= 0),
    fat_per_100g REAL NOT NULL CHECK (fat_per_100g >= 0),
    calories_per_100g INTEGER NOT NULL CHECK (calories_per_100g >= 0),
    default_serving_g REAL NOT NULL CHECK (default_serving_g > 0),
    default_unit TEXT NOT NULL CHECK (default_unit IN ('g', 'ml', 'ud')),
    sort_order INTEGER NOT NULL UNIQUE CHECK (sort_order >= 0)
);

CREATE TABLE allergens (
    name TEXT PRIMARY KEY NOT NULL
);

CREATE TABLE food_allergens (
    food_id TEXT NOT NULL REFERENCES foods(id) ON DELETE CASCADE,
    allergen_name TEXT NOT NULL REFERENCES allergens(name),
    PRIMARY KEY (food_id, allergen_name)
);

CREATE TABLE recipes (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    name_en TEXT NOT NULL,
    preparation TEXT NOT NULL,
    preparation_en TEXT NOT NULL,
    min_servings REAL NOT NULL CHECK (min_servings > 0),
    max_servings REAL NOT NULL CHECK (max_servings >= min_servings),
    sort_order INTEGER NOT NULL UNIQUE CHECK (sort_order >= 0)
);

CREATE TABLE recipe_meal_types (
    recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
    meal_type TEXT NOT NULL CHECK (meal_type IN ('breakfast', 'snack', 'main')),
    PRIMARY KEY (recipe_id, meal_type)
);

CREATE TABLE recipe_ingredients (
    recipe_id TEXT NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
    food_id TEXT NOT NULL REFERENCES foods(id),
    grams REAL NOT NULL CHECK (grams > 0),
    position INTEGER NOT NULL CHECK (position >= 0),
    PRIMARY KEY (recipe_id, food_id),
    UNIQUE (recipe_id, position)
);

CREATE INDEX recipe_ingredients_food ON recipe_ingredients(food_id);
CREATE INDEX food_allergens_allergen ON food_allergens(allergen_name);
