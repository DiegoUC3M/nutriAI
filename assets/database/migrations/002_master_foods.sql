-- Catalog v2 (1.0.8). Runs once on databases created by 1.0.7 (v1) and
-- right after v1 on new installs. Never edit it once released: add 003.
--
-- Brings back the two foods that master added before the SQLite catalog
-- (rice cakes and soy drink, gluten- and lactose-free), adds dishes that
-- use them, and keeps egg whites in grams on the shopping list, as master
-- showed them (1.0.7 stored 'ud' but never displayed units).

-- Tortitas de arroz
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tortitas_de_arroz', 'Tortitas de arroz', 'carb', 'cerealTuberculo',
    8.0, 81.0, 2.8, 387,
    30.0, 'g', 104
);

-- Bebida de soja
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'bebida_de_soja', 'Bebida de soja', 'dairy', 'lacteo',
    3.0, 1.0, 1.8, 33,
    250.0, 'ml', 105
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('bebida_de_soja', 'Soja');

UPDATE foods SET default_unit = 'g' WHERE id = 'claras_de_huevo';

-- Tortitas de arroz con huevos revueltos y batido de soja
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tortitas_arroz_huevo_soja', 'Tortitas de arroz con huevos revueltos y batido de soja', 'Rice cakes with scrambled eggs and a soy shake',
    'Haz los huevos revueltos y sírvelos sobre las tortitas de arroz. Tritura la bebida de soja con las fresas y sírvela aparte.',
    'Scramble the eggs and serve them on the rice cakes. Blend the soy drink with the strawberries and serve it on the side.',
    0.6, 2.0, 42
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tortitas_arroz_huevo_soja', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tortitas_arroz_huevo_soja', 'tortitas_de_arroz', 40.0, 0),
    ('tortitas_arroz_huevo_soja', 'huevos', 100.0, 1),
    ('tortitas_arroz_huevo_soja', 'bebida_de_soja', 250.0, 2),
    ('tortitas_arroz_huevo_soja', 'fresas', 100.0, 3);

-- Tortitas de arroz con pavo y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tortitas_arroz_pavo', 'Tortitas de arroz con pavo y tomate', 'Rice cakes with turkey and tomato',
    'Cubre las tortitas de arroz con el pavo y el tomate en rodajas.',
    'Top the rice cakes with the turkey and sliced tomato.',
    0.5, 1.8, 43
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tortitas_arroz_pavo', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tortitas_arroz_pavo', 'tortitas_de_arroz', 30.0, 0),
    ('tortitas_arroz_pavo', 'pavo', 60.0, 1),
    ('tortitas_arroz_pavo', 'tomate', 60.0, 2);

-- Batido de soja con plátano
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'batido_soja_platano', 'Batido de soja con plátano', 'Soy and banana shake',
    'Tritura la bebida de soja con el plátano hasta que quede cremoso.',
    'Blend the soy drink with the banana until smooth.',
    0.5, 1.8, 44
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('batido_soja_platano', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('batido_soja_platano', 'bebida_de_soja', 250.0, 0),
    ('batido_soja_platano', 'platano', 100.0, 1);
