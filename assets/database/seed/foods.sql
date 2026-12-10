-- Initial food catalog. Preserve these IDs in future migrations.
-- Nutrients per 100 g: cooked/ready to eat, except dry oats.
INSERT INTO allergens (name) VALUES
    ('Apio'),
    ('Frutas'),
    ('Frutos secos'),
    ('Gluten'),
    ('Huevo'),
    ('Lactosa'),
    ('Mariscos'),
    ('Pescado'),
    ('Semillas'),
    ('Soja');

-- Pollo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pollo', 'Pollo', 'protein', 'carne',
    27.0, 0.0, 3.6, 143,
    150.0, 'g', 0
);

-- Pavo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pavo', 'Pavo', 'protein', 'carne',
    29.0, 0.0, 1.0, 127,
    150.0, 'g', 1
);

-- Ternera
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'ternera', 'Ternera', 'protein', 'carne',
    26.0, 0.0, 8.0, 176,
    150.0, 'g', 2
);

-- Cerdo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'cerdo', 'Cerdo', 'protein', 'carne',
    25.0, 0.0, 10.0, 190,
    150.0, 'g', 3
);

-- Conejo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'conejo', 'Conejo', 'protein', 'carne',
    21.0, 0.0, 3.5, 136,
    150.0, 'g', 4
);

-- Cordero
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'cordero', 'Cordero', 'protein', 'carne',
    25.0, 0.0, 14.0, 230,
    150.0, 'g', 5
);

-- Pechuga de pato
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pechuga_de_pato', 'Pechuga de pato', 'protein', 'carne',
    23.5, 0.0, 6.0, 159,
    150.0, 'g', 6
);

-- Salmón
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'salmon', 'Salmón', 'protein', 'pescado',
    20.0, 0.0, 13.0, 208,
    150.0, 'g', 7
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('salmon', 'Pescado');

-- Atún
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'atun', 'Atún', 'protein', 'pescado',
    23.0, 0.0, 5.0, 137,
    150.0, 'g', 8
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('atun', 'Pescado');

-- Merluza
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'merluza', 'Merluza', 'protein', 'pescado',
    17.0, 0.0, 0.7, 74,
    180.0, 'g', 9
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('merluza', 'Pescado');

-- Sardinas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'sardinas', 'Sardinas', 'protein', 'pescado',
    21.0, 0.0, 9.0, 169,
    120.0, 'g', 10
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('sardinas', 'Pescado');

-- Lubina
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'lubina', 'Lubina', 'protein', 'pescado',
    18.0, 0.0, 2.0, 97,
    180.0, 'g', 11
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('lubina', 'Pescado');

-- Bacalao
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'bacalao', 'Bacalao', 'protein', 'pescado',
    18.0, 0.0, 0.7, 82,
    180.0, 'g', 12
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('bacalao', 'Pescado');

-- Emperador
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'emperador', 'Emperador', 'protein', 'pescado',
    19.7, 0.0, 6.7, 144,
    150.0, 'g', 13
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('emperador', 'Pescado');

-- Gambas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'gambas', 'Gambas', 'protein', 'marisco',
    24.0, 0.2, 0.3, 99,
    150.0, 'g', 14
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('gambas', 'Mariscos');

-- Calamares
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'calamares', 'Calamares', 'protein', 'marisco',
    17.0, 1.8, 1.4, 92,
    150.0, 'g', 15
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('calamares', 'Mariscos');

-- Pulpo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pulpo', 'Pulpo', 'protein', 'marisco',
    25.4, 2.2, 1.0, 82,
    150.0, 'g', 16
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pulpo', 'Mariscos');

-- Sepia
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'sepia', 'Sepia', 'protein', 'marisco',
    16.1, 0.8, 0.7, 79,
    150.0, 'g', 17
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('sepia', 'Mariscos');

-- Mejillones
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'mejillones', 'Mejillones', 'protein', 'marisco',
    11.9, 3.7, 2.2, 86,
    150.0, 'g', 18
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('mejillones', 'Mariscos');

-- Chirlas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'chirlas', 'Chirlas', 'protein', 'marisco',
    12.8, 2.2, 0.6, 56,
    150.0, 'g', 19
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('chirlas', 'Mariscos');

-- Huevos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'huevos', 'Huevos', 'protein', 'carne',
    13.0, 1.1, 11.0, 155,
    120.0, 'ud', 20
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('huevos', 'Huevo');

-- Claras de huevo
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'claras_de_huevo', 'Claras de huevo', 'protein', 'carne',
    11.0, 0.7, 0.2, 52,
    150.0, 'ud', 21
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('claras_de_huevo', 'Huevo');

-- Lentejas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'lentejas', 'Lentejas', 'protein', 'legumbre',
    9.0, 20.0, 0.4, 116,
    180.0, 'g', 22
);

-- Garbanzos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'garbanzos', 'Garbanzos', 'protein', 'legumbre',
    8.9, 27.0, 2.6, 164,
    180.0, 'g', 23
);

-- Alubias
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'alubias', 'Alubias', 'protein', 'legumbre',
    8.7, 21.0, 0.5, 127,
    180.0, 'g', 24
);

-- Tofu
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tofu', 'Tofu', 'protein', 'legumbre',
    8.0, 1.9, 4.8, 76,
    200.0, 'g', 25
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('tofu', 'Soja');

-- Tempeh
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tempeh', 'Tempeh', 'protein', 'legumbre',
    19.0, 9.4, 11.0, 192,
    150.0, 'g', 26
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('tempeh', 'Soja');

-- Habas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'habas', 'Habas', 'protein', 'legumbre',
    7.6, 18.0, 0.4, 88,
    150.0, 'g', 27
);

-- Arroz
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'arroz', 'Arroz', 'carb', 'cerealTuberculo',
    2.7, 28.0, 0.3, 130,
    150.0, 'g', 28
);

-- Pasta
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pasta', 'Pasta', 'carb', 'cerealTuberculo',
    5.0, 25.0, 0.9, 131,
    150.0, 'g', 29
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pasta', 'Gluten');

-- Pan integral
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pan_integral', 'Pan integral', 'carb', 'cerealTuberculo',
    13.0, 41.0, 3.5, 247,
    60.0, 'g', 30
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pan_integral', 'Gluten');

-- Avena
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'avena', 'Avena', 'carb', 'cerealTuberculo',
    13.0, 66.0, 6.5, 389,
    50.0, 'g', 31
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('avena', 'Gluten');

-- Patata
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'patata', 'Patata', 'carb', 'cerealTuberculo',
    2.0, 17.0, 0.1, 77,
    200.0, 'g', 32
);

-- Boniato
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'boniato', 'Boniato', 'carb', 'cerealTuberculo',
    1.6, 20.0, 0.1, 86,
    200.0, 'g', 33
);

-- Quinoa
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'quinoa', 'Quinoa', 'carb', 'cerealTuberculo',
    4.4, 21.0, 1.9, 120,
    150.0, 'g', 34
);

-- Cuscús
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'cuscus', 'Cuscús', 'carb', 'cerealTuberculo',
    3.8, 23.0, 0.2, 112,
    150.0, 'g', 35
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('cuscus', 'Gluten');

-- Maíz
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'maiz', 'Maíz', 'carb', 'cerealTuberculo',
    3.3, 19.0, 1.5, 96,
    150.0, 'g', 36
);

-- Tortillas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tortillas', 'Tortillas', 'carb', 'cerealTuberculo',
    8.0, 44.0, 7.0, 270,
    50.0, 'g', 37
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('tortillas', 'Gluten');

-- Arroz integral
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'arroz_integral', 'Arroz integral', 'carb', 'cerealTuberculo',
    2.6, 23.0, 0.9, 111,
    150.0, 'g', 38
);

-- Pasta integral
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pasta_integral', 'Pasta integral', 'carb', 'cerealTuberculo',
    5.3, 25.0, 0.5, 124,
    150.0, 'g', 39
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pasta_integral', 'Gluten');

-- Pan de centeno
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pan_de_centeno', 'Pan de centeno', 'carb', 'cerealTuberculo',
    8.5, 48.0, 3.3, 259,
    60.0, 'g', 40
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pan_de_centeno', 'Gluten');

-- Almendras
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'almendras', 'Almendras', 'fat', 'frutoSeco',
    21.0, 22.0, 49.0, 579,
    30.0, 'g', 41
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('almendras', 'Frutos secos');

-- Nueces
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'nueces', 'Nueces', 'fat', 'frutoSeco',
    15.0, 14.0, 65.0, 654,
    25.0, 'g', 42
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('nueces', 'Frutos secos');

-- Pistachos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pistachos', 'Pistachos', 'fat', 'frutoSeco',
    20.0, 28.0, 45.0, 560,
    30.0, 'g', 43
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pistachos', 'Frutos secos');

-- Anacardos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'anacardos', 'Anacardos', 'fat', 'frutoSeco',
    18.0, 30.0, 44.0, 553,
    30.0, 'g', 44
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('anacardos', 'Frutos secos');

-- Mantequilla de cacahuete
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'mantequilla_de_cacahuete', 'Mantequilla de cacahuete', 'fat', 'frutoSeco',
    25.0, 20.0, 50.0, 588,
    20.0, 'g', 45
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('mantequilla_de_cacahuete', 'Frutos secos');

-- Avellanas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'avellanas', 'Avellanas', 'fat', 'frutoSeco',
    15.0, 17.0, 61.0, 628,
    30.0, 'g', 46
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('avellanas', 'Frutos secos');

-- Pipas de calabaza
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pipas_de_calabaza', 'Pipas de calabaza', 'fat', 'semilla',
    30.0, 11.0, 49.0, 559,
    25.0, 'g', 47
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pipas_de_calabaza', 'Semillas');

-- Semillas de chía
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'semillas_de_chia', 'Semillas de chía', 'fat', 'semilla',
    17.0, 42.0, 31.0, 486,
    15.0, 'g', 48
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('semillas_de_chia', 'Semillas');

-- Semillas de lino
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'semillas_de_lino', 'Semillas de lino', 'fat', 'semilla',
    18.0, 29.0, 42.0, 534,
    15.0, 'g', 49
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('semillas_de_lino', 'Semillas');

-- Tahini
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tahini', 'Tahini', 'fat', 'semilla',
    17.0, 21.0, 48.0, 595,
    15.0, 'g', 50
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('tahini', 'Semillas');

-- Aceite de oliva
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'aceite_de_oliva', 'Aceite de oliva', 'fat', 'verdura',
    0.0, 0.0, 100.0, 884,
    15.0, 'ml', 51
);

-- Aguacate
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'aguacate', 'Aguacate', 'fat', 'fruta',
    2.0, 8.5, 14.7, 160,
    80.0, 'g', 52
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('aguacate', 'Frutas');

-- Aceitunas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'aceitunas', 'Aceitunas', 'fat', 'verdura',
    1.0, 4.0, 15.0, 145,
    30.0, 'g', 53
);

-- Brócoli
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'brocoli', 'Brócoli', 'vegetable', 'verdura',
    2.8, 7.0, 0.4, 34,
    150.0, 'g', 54
);

-- Espinacas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'espinacas', 'Espinacas', 'vegetable', 'verdura',
    2.9, 3.6, 0.4, 23,
    100.0, 'g', 55
);

-- Tomate
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'tomate', 'Tomate', 'vegetable', 'verdura',
    0.9, 3.9, 0.2, 18,
    150.0, 'g', 56
);

-- Pepino
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pepino', 'Pepino', 'vegetable', 'verdura',
    0.7, 3.6, 0.1, 15,
    120.0, 'g', 57
);

-- Zanahoria
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'zanahoria', 'Zanahoria', 'vegetable', 'verdura',
    0.9, 10.0, 0.2, 41,
    120.0, 'g', 58
);

-- Calabacín
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'calabacin', 'Calabacín', 'vegetable', 'verdura',
    1.2, 3.1, 0.3, 17,
    150.0, 'g', 59
);

-- Pimiento
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pimiento', 'Pimiento', 'vegetable', 'verdura',
    1.0, 6.0, 0.3, 26,
    130.0, 'g', 60
);

-- Cebolla
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'cebolla', 'Cebolla', 'vegetable', 'verdura',
    1.1, 9.3, 0.1, 40,
    80.0, 'g', 61
);

-- Lechuga
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'lechuga', 'Lechuga', 'vegetable', 'verdura',
    1.4, 2.9, 0.2, 15,
    80.0, 'g', 62
);

-- Champiñones
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'champinones', 'Champiñones', 'vegetable', 'verdura',
    3.1, 3.3, 0.3, 22,
    120.0, 'g', 63
);

-- Judías verdes
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'judias_verdes', 'Judías verdes', 'vegetable', 'verdura',
    1.8, 7.0, 0.1, 31,
    150.0, 'g', 64
);

-- Espárragos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'esparragos', 'Espárragos', 'vegetable', 'verdura',
    2.2, 3.9, 0.1, 20,
    150.0, 'g', 65
);

-- Coliflor
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'coliflor', 'Coliflor', 'vegetable', 'verdura',
    1.9, 5.0, 0.3, 25,
    150.0, 'g', 66
);

-- Berenjena
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'berenjena', 'Berenjena', 'vegetable', 'verdura',
    1.0, 6.0, 0.2, 25,
    150.0, 'g', 67
);

-- Alcachofa
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'alcachofa', 'Alcachofa', 'vegetable', 'verdura',
    3.3, 11.0, 0.2, 47,
    120.0, 'g', 68
);

-- Remolacha
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'remolacha', 'Remolacha', 'vegetable', 'verdura',
    1.6, 10.0, 0.2, 43,
    120.0, 'g', 69
);

-- Acelgas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'acelgas', 'Acelgas', 'vegetable', 'verdura',
    1.8, 3.7, 0.2, 19,
    150.0, 'g', 70
);

-- Col lombarda
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'col_lombarda', 'Col lombarda', 'vegetable', 'verdura',
    1.4, 7.4, 0.2, 31,
    120.0, 'g', 71
);

-- Apio
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'apio', 'Apio', 'vegetable', 'verdura',
    0.7, 3.0, 0.2, 14,
    100.0, 'g', 72
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('apio', 'Apio');

-- Setas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'setas', 'Setas', 'vegetable', 'verdura',
    2.5, 4.0, 0.3, 25,
    120.0, 'g', 73
);

-- Guisantes
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'guisantes', 'Guisantes', 'vegetable', 'verdura',
    5.4, 14.0, 0.4, 81,
    120.0, 'g', 74
);

-- Maíz dulce
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'maiz_dulce', 'Maíz dulce', 'vegetable', 'verdura',
    3.2, 19.0, 1.2, 86,
    120.0, 'g', 75
);

-- Plátano
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'platano', 'Plátano', 'fruit', 'fruta',
    1.1, 23.0, 0.3, 89,
    120.0, 'ud', 76
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('platano', 'Frutas');

-- Manzana
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'manzana', 'Manzana', 'fruit', 'fruta',
    0.3, 14.0, 0.2, 52,
    180.0, 'ud', 77
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('manzana', 'Frutas');

-- Naranja
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'naranja', 'Naranja', 'fruit', 'fruta',
    0.9, 12.0, 0.1, 47,
    200.0, 'ud', 78
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('naranja', 'Frutas');

-- Fresas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'fresas', 'Fresas', 'fruit', 'fruta',
    0.7, 7.7, 0.3, 32,
    150.0, 'g', 79
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('fresas', 'Frutas');

-- Arándanos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'arandanos', 'Arándanos', 'fruit', 'fruta',
    0.7, 14.0, 0.3, 57,
    100.0, 'g', 80
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('arandanos', 'Frutas');

-- Kiwi
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'kiwi', 'Kiwi', 'fruit', 'fruta',
    1.1, 15.0, 0.5, 61,
    150.0, 'ud', 81
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('kiwi', 'Frutas');

-- Piña
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pina', 'Piña', 'fruit', 'fruta',
    0.5, 13.0, 0.1, 50,
    150.0, 'g', 82
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pina', 'Frutas');

-- Mango
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'mango', 'Mango', 'fruit', 'fruta',
    0.8, 15.0, 0.4, 60,
    150.0, 'g', 83
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('mango', 'Frutas');

-- Uvas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'uvas', 'Uvas', 'fruit', 'fruta',
    0.7, 18.0, 0.2, 69,
    120.0, 'g', 84
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('uvas', 'Frutas');

-- Pera
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'pera', 'Pera', 'fruit', 'fruta',
    0.4, 15.0, 0.1, 57,
    180.0, 'ud', 85
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('pera', 'Frutas');

-- Sandía
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'sandia', 'Sandía', 'fruit', 'fruta',
    0.6, 7.6, 0.2, 30,
    200.0, 'g', 86
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('sandia', 'Frutas');

-- Melón
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'melon', 'Melón', 'fruit', 'fruta',
    0.8, 8.2, 0.2, 34,
    200.0, 'g', 87
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('melon', 'Frutas');

-- Papaya
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'papaya', 'Papaya', 'fruit', 'fruta',
    0.5, 11.0, 0.3, 43,
    150.0, 'g', 88
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('papaya', 'Frutas');

-- Granada
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'granada', 'Granada', 'fruit', 'fruta',
    1.7, 19.0, 1.2, 83,
    120.0, 'ud', 89
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('granada', 'Frutas');

-- Higos
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'higos', 'Higos', 'fruit', 'fruta',
    0.8, 19.0, 0.3, 74,
    100.0, 'g', 90
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('higos', 'Frutas');

-- Melocotón
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'melocoton', 'Melocotón', 'fruit', 'fruta',
    0.9, 10.0, 0.3, 39,
    170.0, 'ud', 91
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('melocoton', 'Frutas');

-- Mandarina
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'mandarina', 'Mandarina', 'fruit', 'fruta',
    0.8, 13.0, 0.3, 53,
    150.0, 'ud', 92
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('mandarina', 'Frutas');

-- Cerezas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'cerezas', 'Cerezas', 'fruit', 'fruta',
    1.1, 16.0, 0.2, 63,
    120.0, 'g', 93
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('cerezas', 'Frutas');

-- Frambuesas
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'frambuesas', 'Frambuesas', 'fruit', 'fruta',
    1.2, 12.0, 0.7, 52,
    125.0, 'g', 94
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('frambuesas', 'Frutas');

-- Yogur griego
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'yogur_griego', 'Yogur griego', 'dairy', 'lacteo',
    10.0, 3.6, 5.0, 97,
    170.0, 'ud', 95
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('yogur_griego', 'Lactosa');

-- Leche desnatada
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'leche_desnatada', 'Leche desnatada', 'dairy', 'lacteo',
    3.4, 5.0, 0.1, 34,
    250.0, 'ml', 96
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('leche_desnatada', 'Lactosa');

-- Queso fresco
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'queso_fresco', 'Queso fresco', 'dairy', 'lacteo',
    11.0, 3.3, 8.0, 174,
    80.0, 'g', 97
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('queso_fresco', 'Lactosa');

-- Requesón
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'requeson', 'Requesón', 'dairy', 'lacteo',
    11.0, 3.4, 4.3, 98,
    100.0, 'g', 98
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('requeson', 'Lactosa');

-- Queso cottage
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'queso_cottage', 'Queso cottage', 'dairy', 'lacteo',
    11.0, 3.4, 4.3, 98,
    100.0, 'g', 99
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('queso_cottage', 'Lactosa');

-- Yogur natural
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'yogur_natural', 'Yogur natural', 'dairy', 'lacteo',
    5.0, 7.0, 0.7, 56,
    125.0, 'ud', 100
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('yogur_natural', 'Lactosa');

-- Leche entera
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'leche_entera', 'Leche entera', 'dairy', 'lacteo',
    3.2, 4.8, 3.6, 64,
    250.0, 'ml', 101
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('leche_entera', 'Lactosa');

-- Leche semi
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'leche_semi', 'Leche semi', 'dairy', 'lacteo',
    3.3, 4.8, 1.6, 46,
    250.0, 'ml', 102
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('leche_semi', 'Lactosa');

-- Kéfir
INSERT INTO foods (
    id, name, category, display_group,
    protein_per_100g, carbs_per_100g, fat_per_100g, calories_per_100g,
    default_serving_g, default_unit, sort_order
) VALUES (
    'kefir', 'Kéfir', 'dairy', 'lacteo',
    3.3, 4.0, 1.0, 41,
    200.0, 'ml', 103
);
INSERT INTO food_allergens (food_id, allergen_name) VALUES
    ('kefir', 'Lactosa');
