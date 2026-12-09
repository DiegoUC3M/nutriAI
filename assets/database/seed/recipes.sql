-- Initial recipe catalog. Each block defines a complete dish and its ingredients.
-- Ingredient weights are for one reference serving, on the food catalog basis.

-- Porridge de avena con plátano y cacahuete
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'porridge_platano', 'Porridge de avena con plátano y cacahuete', 'Banana and peanut butter porridge',
    'Cuece la avena con la leche. Añade el plátano en rodajas y la crema de cacahuete.',
    'Cook the oats in milk. Top with sliced banana and peanut butter.',
    0.6, 2.0, 0
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('porridge_platano', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('porridge_platano', 'avena', 60.0, 0),
    ('porridge_platano', 'leche_desnatada', 200.0, 1),
    ('porridge_platano', 'platano', 100.0, 2),
    ('porridge_platano', 'mantequilla_de_cacahuete', 15.0, 3);

-- Tostadas con huevo y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tostadas_huevo_tomate', 'Tostadas con huevo y tomate', 'Egg and tomato toast',
    'Tuesta el pan, cocina los huevos y sírvelos con tomate y el aceite.',
    'Toast the bread, cook the eggs and serve with tomato and olive oil.',
    0.6, 2.0, 1
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tostadas_huevo_tomate', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tostadas_huevo_tomate', 'pan_integral', 90.0, 0),
    ('tostadas_huevo_tomate', 'huevos', 100.0, 1),
    ('tostadas_huevo_tomate', 'tomate', 100.0, 2),
    ('tostadas_huevo_tomate', 'aceite_de_oliva', 5.0, 3);

-- Bol de yogur con avena, fresas y nueces
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'bol_yogur_avena', 'Bol de yogur con avena, fresas y nueces', 'Yogurt bowl with oats, strawberries and walnuts',
    'Mezcla el yogur con la avena. Añade las fresas y las nueces troceadas.',
    'Mix the yogurt with oats. Top with strawberries and chopped walnuts.',
    0.6, 2.0, 2
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('bol_yogur_avena', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('bol_yogur_avena', 'yogur_griego', 200.0, 0),
    ('bol_yogur_avena', 'avena', 50.0, 1),
    ('bol_yogur_avena', 'fresas', 120.0, 2),
    ('bol_yogur_avena', 'nueces', 15.0, 3);

-- Tostadas de pavo y aguacate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tostadas_pavo_aguacate', 'Tostadas de pavo y aguacate', 'Turkey and avocado toast',
    'Tuesta el pan y cubre con aguacate, pavo cocinado y tomate.',
    'Toast the bread and top with avocado, cooked turkey and tomato.',
    0.6, 2.0, 3
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tostadas_pavo_aguacate', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tostadas_pavo_aguacate', 'pan_integral', 100.0, 0),
    ('tostadas_pavo_aguacate', 'pavo', 80.0, 1),
    ('tostadas_pavo_aguacate', 'aguacate', 60.0, 2),
    ('tostadas_pavo_aguacate', 'tomate', 80.0, 3);

-- Tortitas de avena y plátano con yogur
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tortitas_avena', 'Tortitas de avena y plátano con yogur', 'Oat and banana pancakes with yogurt',
    'Tritura avena, huevo y plátano. Cocina pequeñas tortitas con el aceite y sirve con yogur.',
    'Blend oats, eggs and banana. Cook small pancakes in the oil and serve with yogurt.',
    0.6, 2.0, 4
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tortitas_avena', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tortitas_avena', 'avena', 50.0, 0),
    ('tortitas_avena', 'huevos', 100.0, 1),
    ('tortitas_avena', 'platano', 100.0, 2),
    ('tortitas_avena', 'yogur_natural', 100.0, 3),
    ('tortitas_avena', 'aceite_de_oliva', 3.0, 4);

-- Revuelto de patata y espinacas
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'revuelto_patata', 'Revuelto de patata y espinacas', 'Potato and spinach scrambled eggs',
    'Saltea la patata cocida y las espinacas. Añade huevo y claras y remueve hasta cuajar.',
    'Sauté the cooked potato and spinach. Add eggs and egg whites and stir until set.',
    0.6, 2.0, 5
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('revuelto_patata', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('revuelto_patata', 'huevos', 100.0, 0),
    ('revuelto_patata', 'claras_de_huevo', 100.0, 1),
    ('revuelto_patata', 'patata', 200.0, 2),
    ('revuelto_patata', 'espinacas', 80.0, 3),
    ('revuelto_patata', 'aceite_de_oliva', 8.0, 4);

-- Bol de quinoa, manzana y almendras
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'quinoa_manzana', 'Bol de quinoa, manzana y almendras', 'Quinoa, apple and almond bowl',
    'Sirve la quinoa cocida templada con manzana en dados y almendras picadas.',
    'Serve warm cooked quinoa with diced apple and chopped almonds.',
    0.6, 2.0, 6
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('quinoa_manzana', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('quinoa_manzana', 'quinoa', 200.0, 0),
    ('quinoa_manzana', 'manzana', 150.0, 1),
    ('quinoa_manzana', 'almendras', 30.0, 2);

-- Tostadas con requesón y arándanos
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tostadas_requeson', 'Tostadas con requesón y arándanos', 'Cottage cheese and blueberry toast',
    'Unta el requesón en el pan tostado y añade arándanos y nueces.',
    'Spread cottage cheese on toast and top with blueberries and walnuts.',
    0.6, 2.0, 7
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tostadas_requeson', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tostadas_requeson', 'pan_de_centeno', 90.0, 0),
    ('tostadas_requeson', 'requeson', 150.0, 1),
    ('tostadas_requeson', 'arandanos', 100.0, 2),
    ('tostadas_requeson', 'nueces', 15.0, 3);

-- Revuelto de tofu con patata y champiñones
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tofu_patata_desayuno', 'Revuelto de tofu con patata y champiñones', 'Tofu scramble with potato and mushrooms',
    'Saltea los champiñones y la patata cocida. Incorpora el tofu desmenuzado y cocina junto.',
    'Sauté mushrooms and cooked potato. Add crumbled tofu and cook together.',
    0.6, 2.0, 8
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tofu_patata_desayuno', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tofu_patata_desayuno', 'tofu', 180.0, 0),
    ('tofu_patata_desayuno', 'patata', 200.0, 1),
    ('tofu_patata_desayuno', 'champinones', 100.0, 2),
    ('tofu_patata_desayuno', 'aceite_de_oliva', 8.0, 3);

-- Bol de maíz con huevo y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'arepa_maiz_huevo', 'Bol de maíz con huevo y tomate', 'Corn bowl with eggs and tomato',
    'Saltea el maíz con tomate y sirve con los huevos cocinados al gusto.',
    'Sauté corn with tomato and serve with cooked eggs.',
    0.6, 2.0, 9
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('arepa_maiz_huevo', 'breakfast');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('arepa_maiz_huevo', 'maiz', 180.0, 0),
    ('arepa_maiz_huevo', 'huevos', 100.0, 1),
    ('arepa_maiz_huevo', 'tomate', 100.0, 2),
    ('arepa_maiz_huevo', 'aceite_de_oliva', 5.0, 3);

-- Yogur con frutos rojos y almendras
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'yogur_frutos_rojos', 'Yogur con frutos rojos y almendras', 'Yogurt with berries and almonds',
    'Sirve el yogur con las fresas cortadas y las almendras.',
    'Top the yogurt with sliced strawberries and almonds.',
    0.5, 1.8, 10
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('yogur_frutos_rojos', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('yogur_frutos_rojos', 'yogur_griego', 150.0, 0),
    ('yogur_frutos_rojos', 'fresas', 100.0, 1),
    ('yogur_frutos_rojos', 'almendras', 10.0, 2);

-- Hummus con bastones de zanahoria
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'hummus_zanahoria', 'Hummus con bastones de zanahoria', 'Hummus with carrot sticks',
    'Tritura los garbanzos cocidos con tahini, aceite y un poco de agua. Sirve con zanahoria.',
    'Blend cooked chickpeas with tahini, oil and a little water. Serve with carrot sticks.',
    0.5, 1.8, 11
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('hummus_zanahoria', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('hummus_zanahoria', 'garbanzos', 80.0, 0),
    ('hummus_zanahoria', 'tahini', 8.0, 1),
    ('hummus_zanahoria', 'aceite_de_oliva', 3.0, 2),
    ('hummus_zanahoria', 'zanahoria', 100.0, 3);

-- Tostada de queso fresco y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tostada_queso_tomate', 'Tostada de queso fresco y tomate', 'Fresh cheese and tomato toast',
    'Tuesta el pan y coloca encima el queso fresco y el tomate.',
    'Toast the bread and top with fresh cheese and tomato.',
    0.5, 1.8, 12
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tostada_queso_tomate', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tostada_queso_tomate', 'pan_integral', 40.0, 0),
    ('tostada_queso_tomate', 'queso_fresco', 60.0, 1),
    ('tostada_queso_tomate', 'tomate', 60.0, 2);

-- Manzana con crema de cacahuete
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'manzana_cacahuete', 'Manzana con crema de cacahuete', 'Apple with peanut butter',
    'Corta la manzana en gajos y acompaña con crema de cacahuete.',
    'Slice the apple and serve with peanut butter.',
    0.5, 1.8, 13
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('manzana_cacahuete', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('manzana_cacahuete', 'manzana', 160.0, 0),
    ('manzana_cacahuete', 'mantequilla_de_cacahuete', 20.0, 1);

-- Batido de kéfir y plátano
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'kefir_platano', 'Batido de kéfir y plátano', 'Kefir and banana smoothie',
    'Tritura el kéfir con el plátano hasta obtener un batido.',
    'Blend the kefir and banana until smooth.',
    0.5, 1.8, 14
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('kefir_platano', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('kefir_platano', 'kefir', 200.0, 0),
    ('kefir_platano', 'platano', 100.0, 1);

-- Queso cottage con piña
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'cottage_pina', 'Queso cottage con piña', 'Cottage cheese with pineapple',
    'Mezcla el queso cottage con la piña en dados.',
    'Mix cottage cheese with diced pineapple.',
    0.5, 1.8, 15
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('cottage_pina', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('cottage_pina', 'queso_cottage', 180.0, 0),
    ('cottage_pina', 'pina', 120.0, 1);

-- Bocadillo de pavo y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'bocadillo_pavo', 'Bocadillo de pavo y tomate', 'Turkey and tomato sandwich',
    'Rellena el pan con pavo cocinado y rodajas de tomate.',
    'Fill the bread with cooked turkey and sliced tomato.',
    0.5, 1.8, 16
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('bocadillo_pavo', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('bocadillo_pavo', 'pan_integral', 50.0, 0),
    ('bocadillo_pavo', 'pavo', 60.0, 1),
    ('bocadillo_pavo', 'tomate', 50.0, 2);

-- Macedonia de naranja y kiwi
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'ensalada_fruta', 'Macedonia de naranja y kiwi', 'Orange and kiwi fruit salad',
    'Pela y trocea la fruta. Mezcla y sirve con su propio jugo.',
    'Peel and chop the fruit. Mix and serve with its own juice.',
    0.5, 1.8, 17
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('ensalada_fruta', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('ensalada_fruta', 'naranja', 180.0, 0),
    ('ensalada_fruta', 'kiwi', 100.0, 1);

-- Ración de almendras naturales
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'almendras_naturales', 'Ración de almendras naturales', 'Plain almonds',
    'Sirve la ración de almendras sin añadir otros ingredientes.',
    'Serve the portion of plain almonds.',
    0.5, 1.8, 18
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('almendras_naturales', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('almendras_naturales', 'almendras', 30.0, 0);

-- Plátano al natural
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'platano_natural', 'Plátano al natural', 'Fresh banana',
    'Pela el plátano y sirve la cantidad indicada.',
    'Peel the banana and serve the indicated amount.',
    0.5, 1.8, 19
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('platano_natural', 'snack');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('platano_natural', 'platano', 150.0, 0);

-- Macarrones a la boloñesa
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'macarrones_bolonesa', 'Macarrones a la boloñesa', 'Macaroni bolognese',
    'Sofríe cebolla y zanahoria con el aceite. Añade la ternera picada y cocina bien. Incorpora el tomate, deja reducir y mezcla con los macarrones cocidos.',
    'Sauté onion and carrot in the oil. Add minced beef and cook through. Add tomato, reduce the sauce and mix with cooked macaroni.',
    0.6, 1.8, 20
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('macarrones_bolonesa', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('macarrones_bolonesa', 'pasta', 200.0, 0),
    ('macarrones_bolonesa', 'ternera', 120.0, 1),
    ('macarrones_bolonesa', 'tomate', 150.0, 2),
    ('macarrones_bolonesa', 'cebolla', 40.0, 3),
    ('macarrones_bolonesa', 'zanahoria', 40.0, 4),
    ('macarrones_bolonesa', 'aceite_de_oliva', 8.0, 5);

-- Arroz salteado con pollo y verduras
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'pollo_arroz_verduras', 'Arroz salteado con pollo y verduras', 'Chicken and vegetable fried rice',
    'Cocina el pollo en dados y saltea las verduras con el aceite. Añade el arroz cocido y mezcla al fuego.',
    'Cook diced chicken and sauté the vegetables in the oil. Add cooked rice and stir together over heat.',
    0.6, 1.8, 21
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('pollo_arroz_verduras', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('pollo_arroz_verduras', 'arroz', 200.0, 0),
    ('pollo_arroz_verduras', 'pollo', 140.0, 1),
    ('pollo_arroz_verduras', 'pimiento', 80.0, 2),
    ('pollo_arroz_verduras', 'zanahoria', 60.0, 3),
    ('pollo_arroz_verduras', 'guisantes', 60.0, 4),
    ('pollo_arroz_verduras', 'aceite_de_oliva', 10.0, 5);

-- Filete de ternera con espárragos y patata
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'ternera_esparragos', 'Filete de ternera con espárragos y patata', 'Beef steak with asparagus and potato',
    'Cocina el filete y los espárragos a la plancha. Sirve con patata cocida y el aceite repartido entre las preparaciones.',
    'Grill the steak and asparagus. Serve with boiled potato, dividing the oil between the preparations.',
    0.6, 1.8, 22
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('ternera_esparragos', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('ternera_esparragos', 'ternera', 160.0, 0),
    ('ternera_esparragos', 'esparragos', 150.0, 1),
    ('ternera_esparragos', 'patata', 220.0, 2),
    ('ternera_esparragos', 'aceite_de_oliva', 10.0, 3);

-- Salmón al horno con patata y brócoli
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'salmon_patata', 'Salmón al horno con patata y brócoli', 'Baked salmon with potato and broccoli',
    'Hornea el salmón y la patata con el aceite hasta que estén hechos. Acompaña con brócoli al vapor.',
    'Bake the salmon and potato with oil until cooked. Serve with steamed broccoli.',
    0.6, 1.8, 23
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('salmon_patata', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('salmon_patata', 'salmon', 150.0, 0),
    ('salmon_patata', 'patata', 250.0, 1),
    ('salmon_patata', 'brocoli', 150.0, 2),
    ('salmon_patata', 'aceite_de_oliva', 5.0, 3);

-- Lentejas guisadas con verduras y arroz
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'lentejas_verduras', 'Lentejas guisadas con verduras y arroz', 'Lentil and vegetable stew with rice',
    'Sofríe las verduras con el aceite. Añade las lentejas cocidas y agua, deja guisar y sirve con arroz cocido.',
    'Sauté the vegetables in oil. Add cooked lentils and water, simmer and serve with cooked rice.',
    0.6, 1.8, 24
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('lentejas_verduras', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('lentejas_verduras', 'lentejas', 240.0, 0),
    ('lentejas_verduras', 'arroz', 100.0, 1),
    ('lentejas_verduras', 'zanahoria', 80.0, 2),
    ('lentejas_verduras', 'tomate', 100.0, 3),
    ('lentejas_verduras', 'cebolla', 50.0, 4),
    ('lentejas_verduras', 'aceite_de_oliva', 10.0, 5);

-- Garbanzos con espinacas y huevo
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'garbanzos_espinacas', 'Garbanzos con espinacas y huevo', 'Chickpeas with spinach and egg',
    'Saltea las espinacas con tomate y aceite. Añade los garbanzos cocidos y sirve con huevo cocido.',
    'Sauté spinach with tomato and oil. Add cooked chickpeas and serve with boiled eggs.',
    0.6, 1.8, 25
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('garbanzos_espinacas', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('garbanzos_espinacas', 'garbanzos', 200.0, 0),
    ('garbanzos_espinacas', 'espinacas', 130.0, 1),
    ('garbanzos_espinacas', 'huevos', 100.0, 2),
    ('garbanzos_espinacas', 'tomate', 100.0, 3),
    ('garbanzos_espinacas', 'aceite_de_oliva', 8.0, 4);

-- Pasta con atún y tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'pasta_atun', 'Pasta con atún y tomate', 'Tuna and tomato pasta',
    'Prepara una salsa con cebolla, tomate y aceite. Incorpora atún cocinado o en conserva escurrido y mezcla con la pasta cocida.',
    'Make a sauce with onion, tomato and oil. Add cooked or drained canned tuna and mix with cooked pasta.',
    0.6, 1.8, 26
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('pasta_atun', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('pasta_atun', 'pasta', 220.0, 0),
    ('pasta_atun', 'atun', 130.0, 1),
    ('pasta_atun', 'tomate', 180.0, 2),
    ('pasta_atun', 'cebolla', 40.0, 3),
    ('pasta_atun', 'aceite_de_oliva', 8.0, 4);

-- Merluza con pisto y arroz
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'merluza_pisto', 'Merluza con pisto y arroz', 'Hake with vegetable stew and rice',
    'Cocina lentamente las verduras con el aceite. Haz la merluza al vapor y sirve con el pisto y el arroz cocido.',
    'Slowly cook the vegetables in oil. Steam the hake and serve with the vegetables and cooked rice.',
    0.6, 1.8, 27
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('merluza_pisto', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('merluza_pisto', 'merluza', 200.0, 0),
    ('merluza_pisto', 'arroz', 200.0, 1),
    ('merluza_pisto', 'calabacin', 100.0, 2),
    ('merluza_pisto', 'pimiento', 80.0, 3),
    ('merluza_pisto', 'tomate', 100.0, 4),
    ('merluza_pisto', 'aceite_de_oliva', 15.0, 5);

-- Fajitas de pollo con pimientos
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'fajitas_pollo', 'Fajitas de pollo con pimientos', 'Chicken and pepper fajitas',
    'Saltea pollo, pimiento y cebolla con el aceite. Rellena las tortillas calientes y añade aguacate.',
    'Sauté chicken, pepper and onion in oil. Fill warm tortillas and add avocado.',
    0.6, 1.8, 28
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('fajitas_pollo', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('fajitas_pollo', 'tortillas', 100.0, 0),
    ('fajitas_pollo', 'pollo', 130.0, 1),
    ('fajitas_pollo', 'pimiento', 120.0, 2),
    ('fajitas_pollo', 'cebolla', 60.0, 3),
    ('fajitas_pollo', 'aguacate', 40.0, 4),
    ('fajitas_pollo', 'aceite_de_oliva', 5.0, 5);

-- Cuscús de pavo con verduras
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'cuscus_pavo', 'Cuscús de pavo con verduras', 'Turkey and vegetable couscous',
    'Cocina el pavo y saltea las verduras con el aceite. Mezcla con el cuscús hidratado.',
    'Cook the turkey and sauté the vegetables in oil. Mix with prepared couscous.',
    0.6, 1.8, 29
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('cuscus_pavo', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('cuscus_pavo', 'cuscus', 220.0, 0),
    ('cuscus_pavo', 'pavo', 140.0, 1),
    ('cuscus_pavo', 'calabacin', 100.0, 2),
    ('cuscus_pavo', 'zanahoria', 70.0, 3),
    ('cuscus_pavo', 'aceite_de_oliva', 15.0, 4);

-- Tofu salteado con arroz y brócoli
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tofu_arroz', 'Tofu salteado con arroz y brócoli', 'Tofu stir-fry with rice and broccoli',
    'Dora el tofu con el aceite, saltea las verduras e incorpora el arroz cocido.',
    'Brown the tofu in oil, sauté the vegetables and stir in cooked rice.',
    0.6, 1.8, 30
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tofu_arroz', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tofu_arroz', 'tofu', 220.0, 0),
    ('tofu_arroz', 'arroz', 200.0, 1),
    ('tofu_arroz', 'brocoli', 150.0, 2),
    ('tofu_arroz', 'zanahoria', 60.0, 3),
    ('tofu_arroz', 'aceite_de_oliva', 10.0, 4);

-- Ensalada de quinoa y garbanzos
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'quinoa_garbanzos', 'Ensalada de quinoa y garbanzos', 'Quinoa and chickpea salad',
    'Mezcla quinoa y garbanzos cocidos y fríos con pepino y tomate. Aliña con aceite.',
    'Mix cooled cooked quinoa and chickpeas with cucumber and tomato. Dress with oil.',
    0.6, 1.8, 31
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('quinoa_garbanzos', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('quinoa_garbanzos', 'quinoa', 180.0, 0),
    ('quinoa_garbanzos', 'garbanzos', 160.0, 1),
    ('quinoa_garbanzos', 'pepino', 80.0, 2),
    ('quinoa_garbanzos', 'tomate', 100.0, 3),
    ('quinoa_garbanzos', 'aceite_de_oliva', 10.0, 4);

-- Tortilla de patata con ensalada
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tortilla_patata', 'Tortilla de patata con ensalada', 'Potato omelette with salad',
    'Pocha la cebolla y mezcla con patata cocida y huevo. Cuaja la tortilla por ambos lados y sirve con lechuga y tomate.',
    'Soften the onion and mix with cooked potato and eggs. Cook the omelette on both sides and serve with lettuce and tomato.',
    0.6, 1.8, 32
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tortilla_patata', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tortilla_patata', 'huevos', 150.0, 0),
    ('tortilla_patata', 'patata', 220.0, 1),
    ('tortilla_patata', 'cebolla', 50.0, 2),
    ('tortilla_patata', 'aceite_de_oliva', 10.0, 3),
    ('tortilla_patata', 'lechuga', 80.0, 4),
    ('tortilla_patata', 'tomate', 100.0, 5);

-- Alubias guisadas con pavo
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'alubias_pavo', 'Alubias guisadas con pavo', 'Bean and turkey stew',
    'Sofríe las verduras y el pavo con el aceite. Añade alubias cocidas y agua, y deja guisar hasta que el pavo esté hecho.',
    'Sauté vegetables and turkey in oil. Add cooked beans and water, and simmer until the turkey is cooked through.',
    0.6, 1.8, 33
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('alubias_pavo', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('alubias_pavo', 'alubias', 230.0, 0),
    ('alubias_pavo', 'pavo', 100.0, 1),
    ('alubias_pavo', 'tomate', 120.0, 2),
    ('alubias_pavo', 'zanahoria', 80.0, 3),
    ('alubias_pavo', 'cebolla', 40.0, 4),
    ('alubias_pavo', 'aceite_de_oliva', 12.0, 5);

-- Arroz con gambas y guisantes
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'arroz_gambas', 'Arroz con gambas y guisantes', 'Rice with shrimp and peas',
    'Saltea pimiento y gambas con el aceite. Añade guisantes y arroz cocidos y termina de cocinar junto.',
    'Sauté pepper and shrimp in oil. Add cooked peas and rice and finish cooking together.',
    0.6, 1.8, 34
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('arroz_gambas', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('arroz_gambas', 'arroz', 220.0, 0),
    ('arroz_gambas', 'gambas', 180.0, 1),
    ('arroz_gambas', 'guisantes', 80.0, 2),
    ('arroz_gambas', 'pimiento', 80.0, 3),
    ('arroz_gambas', 'aceite_de_oliva', 15.0, 4);

-- Lomo de cerdo con boniato y judías verdes
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'cerdo_boniato', 'Lomo de cerdo con boniato y judías verdes', 'Pork loin with sweet potato and green beans',
    'Asa el boniato, cocina el lomo a la plancha y cuece las judías. Reparte el aceite entre las preparaciones.',
    'Roast the sweet potato, grill the pork and boil the beans. Divide the oil between the preparations.',
    0.6, 1.8, 35
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('cerdo_boniato', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('cerdo_boniato', 'cerdo', 150.0, 0),
    ('cerdo_boniato', 'boniato', 250.0, 1),
    ('cerdo_boniato', 'judias_verdes', 150.0, 2),
    ('cerdo_boniato', 'aceite_de_oliva', 8.0, 3);

-- Pasta con boloñesa de lentejas
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'pasta_lentejas', 'Pasta con boloñesa de lentejas', 'Pasta with lentil bolognese',
    'Sofríe cebolla y zanahoria, añade tomate y lentejas cocidas y reduce la salsa. Sirve con pasta integral cocida.',
    'Sauté onion and carrot, add tomato and cooked lentils and reduce the sauce. Serve with cooked whole wheat pasta.',
    0.6, 1.8, 36
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('pasta_lentejas', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('pasta_lentejas', 'pasta_integral', 180.0, 0),
    ('pasta_lentejas', 'lentejas', 180.0, 1),
    ('pasta_lentejas', 'tomate', 160.0, 2),
    ('pasta_lentejas', 'cebolla', 40.0, 3),
    ('pasta_lentejas', 'zanahoria', 50.0, 4),
    ('pasta_lentejas', 'aceite_de_oliva', 10.0, 5);

-- Bacalao con patatas en salsa de tomate
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'bacalao_patata', 'Bacalao con patatas en salsa de tomate', 'Cod and potatoes in tomato sauce',
    'Prepara la salsa de tomate y cebolla con el aceite. Añade el bacalao y la patata cocida y cocina hasta que el pescado esté hecho.',
    'Make a tomato and onion sauce with oil. Add cod and cooked potato and simmer until the fish is cooked through.',
    0.6, 1.8, 37
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('bacalao_patata', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('bacalao_patata', 'bacalao', 200.0, 0),
    ('bacalao_patata', 'patata', 280.0, 1),
    ('bacalao_patata', 'tomate', 180.0, 2),
    ('bacalao_patata', 'cebolla', 60.0, 3),
    ('bacalao_patata', 'aceite_de_oliva', 15.0, 4);

-- Pollo con champiñones y arroz integral
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'pollo_champinones', 'Pollo con champiñones y arroz integral', 'Chicken with mushrooms and brown rice',
    'Dora el pollo con el aceite, añade cebolla y champiñones y cocina con un poco de agua. Sirve con arroz integral cocido.',
    'Brown the chicken in oil, add onion and mushrooms and cook with a little water. Serve with cooked brown rice.',
    0.6, 1.8, 38
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('pollo_champinones', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('pollo_champinones', 'pollo', 150.0, 0),
    ('pollo_champinones', 'arroz_integral', 230.0, 1),
    ('pollo_champinones', 'champinones', 150.0, 2),
    ('pollo_champinones', 'cebolla', 50.0, 3),
    ('pollo_champinones', 'aceite_de_oliva', 12.0, 4);

-- Ensalada de patata, atún y judías verdes
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'ensalada_patata_atun', 'Ensalada de patata, atún y judías verdes', 'Potato, tuna and green bean salad',
    'Cuece patata y judías y deja templar. Mezcla con atún cocinado o en conserva escurrido, tomate, aceitunas y aceite.',
    'Boil the potato and beans and let cool. Mix with cooked or drained canned tuna, tomato, olives and oil.',
    0.6, 1.8, 39
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('ensalada_patata_atun', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('ensalada_patata_atun', 'patata', 250.0, 0),
    ('ensalada_patata_atun', 'atun', 130.0, 1),
    ('ensalada_patata_atun', 'judias_verdes', 140.0, 2),
    ('ensalada_patata_atun', 'tomate', 100.0, 3),
    ('ensalada_patata_atun', 'aceitunas', 30.0, 4),
    ('ensalada_patata_atun', 'aceite_de_oliva', 8.0, 5);

-- Tempeh salteado con quinoa y verduras
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'tempeh_quinoa', 'Tempeh salteado con quinoa y verduras', 'Tempeh stir-fry with quinoa and vegetables',
    'Dora el tempeh con el aceite y saltea las verduras. Añade la quinoa cocida y mezcla.',
    'Brown the tempeh in oil and sauté the vegetables. Add cooked quinoa and mix.',
    0.6, 1.8, 40
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('tempeh_quinoa', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('tempeh_quinoa', 'tempeh', 150.0, 0),
    ('tempeh_quinoa', 'quinoa', 180.0, 1),
    ('tempeh_quinoa', 'calabacin', 120.0, 2),
    ('tempeh_quinoa', 'pimiento', 100.0, 3),
    ('tempeh_quinoa', 'aceite_de_oliva', 8.0, 4);

-- Berenjena rellena de ternera y arroz
INSERT INTO recipes (
    id, name, name_en, preparation, preparation_en,
    min_servings, max_servings, sort_order
) VALUES (
    'berenjena_ternera', 'Berenjena rellena de ternera y arroz', 'Eggplant stuffed with beef and rice',
    'Asa la berenjena y vacía la pulpa. Cocina la ternera picada con cebolla, tomate y aceite; mezcla con pulpa y arroz cocido, rellena y hornea.',
    'Roast and scoop out the eggplant. Cook minced beef with onion, tomato and oil; mix with the flesh and cooked rice, fill and bake.',
    0.6, 1.8, 41
);
INSERT INTO recipe_meal_types (recipe_id, meal_type) VALUES
    ('berenjena_ternera', 'main');
INSERT INTO recipe_ingredients (recipe_id, food_id, grams, position) VALUES
    ('berenjena_ternera', 'berenjena', 200.0, 0),
    ('berenjena_ternera', 'ternera', 130.0, 1),
    ('berenjena_ternera', 'arroz', 180.0, 2),
    ('berenjena_ternera', 'tomate', 130.0, 3),
    ('berenjena_ternera', 'cebolla', 40.0, 4),
    ('berenjena_ternera', 'aceite_de_oliva', 8.0, 5);
