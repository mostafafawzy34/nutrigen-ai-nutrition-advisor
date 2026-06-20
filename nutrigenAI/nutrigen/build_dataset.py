"""
NutriGen — Extended Dataset Builder
Adds Egyptian foods + more international everyday foods.
Builds on top of the already-processed outputs/processed_meals.csv (188 foods).
Macros sourced from USDA FoodData Central + Egyptian Nutrition Institute values.
"""

import pandas as pd
import os

# ── All new foods to add ───────────────────────────────────────────────────────
# (label, meal_type, [5 serving sizes in g], cal/100g, protein, carbs, fat, fiber, sugars, sodium)

NEW_FOODS = [

    # ════════════════════════════════════════════════════════════════════════
    # EGYPTIAN BREAKFAST
    # ════════════════════════════════════════════════════════════════════════
    # Foul dishes
    ("foul_baladi",           "breakfast", [150,200,250,300,400], 132,  8.0, 20.0,  2.5, 6.0,  1.0, 380),
    ("foul_with_olive_oil",   "breakfast", [150,200,250,300,400], 168,  8.0, 20.0,  6.5, 6.0,  1.0, 360),
    ("foul_with_tomato",      "breakfast", [150,200,250,300,400], 140,  7.5, 21.0,  3.0, 6.0,  3.0, 390),
    ("foul_with_cumin",       "breakfast", [150,200,250,300,400], 135,  8.0, 20.5,  2.8, 6.5,  1.0, 400),
    # Egg dishes
    ("eggs_with_tomato",      "breakfast", [150,200,250,300,350], 130,  9.0,  6.0,  8.5, 1.0,  4.0, 290),
    ("eggs_with_pastrami",    "breakfast", [150,200,250,300,350], 195, 14.0,  3.0, 14.0, 0.0,  1.0, 580),
    ("eggs_with_sucuk",       "breakfast", [150,200,250,300,350], 220, 14.0,  2.0, 17.0, 0.0,  1.0, 620),
    ("shakshuka",             "breakfast", [200,250,300,350,400], 120,  8.0,  9.0,  6.0, 2.0,  5.0, 480),
    # Breads
    ("aish_baladi",           "breakfast", [ 60, 80,100,120,150], 265,  9.0, 52.0,  2.0, 4.0,  1.5, 430),
    ("aish_fino",             "breakfast", [ 50, 70, 90,110,140], 290,  9.5, 55.0,  3.5, 2.0,  3.0, 490),
    ("feteer_meshaltet",      "breakfast", [100,130,160,200,250], 380,  8.0, 42.0, 20.0, 1.5,  2.0, 420),
    ("kaak",                  "breakfast", [ 50, 70,100,120,150], 410,  9.0, 62.0, 14.0, 2.0,  8.0, 180),
    # Spreads & dips on bread
    ("labneh_zaatar",         "breakfast", [100,130,160,200,250], 195,  8.5, 10.0, 14.0, 1.0,  2.0, 410),
    ("gebna_beyda",           "breakfast", [ 50, 70,100,120,150], 250, 16.0,  2.0, 20.0, 0.0,  0.5, 720),
    ("gebna_romy",            "breakfast", [ 40, 60, 80,100,130], 380, 23.0,  2.0, 31.0, 0.0,  0.5, 980),
    ("tahini_with_honey",     "breakfast", [ 50, 70,100,120,150], 380, 10.0, 28.0, 27.0, 3.0, 16.0, 120),
    ("halawa",                "breakfast", [ 30, 50, 70,100,130], 490,  9.0, 58.0, 25.0, 3.0, 40.0,  80),
    # Drinks counted as breakfast item
    ("tea_with_milk",         "breakfast", [200,250,300,350,400],  40,  1.5,  7.0,  0.8, 0.0,  6.0,  20),
    ("sahlab",                "breakfast", [200,250,300,350,400], 110,  3.5, 20.0,  2.0, 0.5, 14.0,  55),

    # ════════════════════════════════════════════════════════════════════════
    # EGYPTIAN LUNCH  (main meal of the day in Egyptian culture)
    # ════════════════════════════════════════════════════════════════════════
    # Rice dishes
    ("egyptian_rice",         "lunch",     [150,200,250,300,400], 145,  2.8, 30.0,  1.5, 0.8,  0.5, 180),
    ("rice_with_vermicelli",  "lunch",     [150,200,250,300,400], 160,  3.5, 32.0,  2.5, 0.8,  0.5, 210),
    ("rice_with_lentils",     "lunch",     [200,250,300,350,450], 155,  6.0, 28.0,  1.5, 3.5,  0.5, 220),
    ("fattah",                "lunch",     [300,350,400,450,550], 280, 14.0, 36.0,  8.5, 2.0,  3.0, 620),
    # Meat & protein mains
    ("hawawshi",              "lunch",     [200,250,300,350,400], 310, 18.0, 28.0, 13.0, 2.0,  2.5, 580),
    ("kofta_with_rice",       "lunch",     [300,350,400,450,500], 280, 18.0, 28.0, 10.0, 1.5,  2.0, 480),
    ("grilled_kofta_sandwich","lunch",     [200,250,300,350,400], 320, 20.0, 30.0, 12.0, 2.0,  2.5, 520),
    ("liver_sandwich",        "lunch",     [180,220,260,300,360], 310, 22.0, 28.0, 11.0, 2.0,  2.0, 560),
    ("hamam_mashwi",          "lunch",     [250,300,350,400,500], 220, 26.0,  0.0, 13.0, 0.0,  0.0, 290),
    ("roasted_duck",          "lunch",     [200,250,300,350,450], 335, 27.0,  0.0, 25.0, 0.0,  0.0, 320),
    ("grilled_quail",         "lunch",     [150,200,250,300,350], 210, 28.0,  0.0, 11.0, 0.0,  0.0, 260),
    # Vegetable dishes
    ("bamya_with_meat",       "lunch",     [250,300,350,400,500], 165, 12.0, 14.0,  6.5, 4.0,  5.0, 480),
    ("mulukhiyah_soup",       "lunch",     [200,250,300,350,450],  70,  4.5,  8.0,  2.0, 5.0,  2.0, 420),
    ("stuffed_vine_leaves",   "lunch",     [200,250,300,350,400], 195,  7.0, 24.0,  8.0, 3.0,  2.5, 480),
    ("koshari_large",         "lunch",     [300,350,400,450,550], 220,  8.5, 40.0,  3.5, 6.5,  3.5, 380),
    ("pasta_béchamel",        "lunch",     [250,300,350,400,500], 290, 13.0, 30.0, 12.0, 1.5,  3.0, 490),
    ("macarona_bashamel",     "lunch",     [250,300,350,400,500], 295, 13.5, 30.0, 12.5, 1.5,  3.0, 500),
    ("lentil_soup_egyptian",  "lunch",     [200,250,300,350,450], 110,  7.0, 18.0,  1.5, 5.0,  2.0, 360),
    ("shorbet_ads",           "lunch",     [200,250,300,350,450], 108,  6.8, 18.0,  1.2, 5.0,  1.5, 340),
    ("shorbet_khadar",        "lunch",     [200,250,300,350,450],  55,  2.0,  9.0,  1.0, 3.0,  4.0, 380),
    # Salads
    ("salata_baladi",         "lunch",     [150,200,250,300,400],  35,  1.2,  6.5,  0.5, 2.0,  4.0,  20),
    ("fattoush",              "lunch",     [150,200,250,300,400],  95,  2.5, 14.0,  3.5, 2.5,  4.0, 280),
    ("tahini_salad",          "lunch",     [100,130,160,200,250], 145,  4.0, 10.0, 10.0, 2.0,  2.0, 280),

    # ════════════════════════════════════════════════════════════════════════
    # EGYPTIAN DINNER  (lighter meal, often leftovers or simple dishes)
    # ════════════════════════════════════════════════════════════════════════
    ("grilled_fish_baladi",   "dinner",    [200,250,300,350,400], 138, 22.0,  0.0,  5.0, 0.0,  0.0, 290),
    ("sayadeya",              "dinner",    [300,350,400,450,550], 220, 16.0, 24.0,  6.0, 1.5,  1.0, 380),
    ("semak_mashwi",          "dinner",    [200,250,300,350,400], 145, 22.0,  0.0,  6.0, 0.0,  0.0, 310),
    ("chicken_hawawshi",      "dinner",    [200,250,300,350,400], 275, 20.0, 22.0, 11.0, 1.5,  2.0, 490),
    ("fatta_rice_bread",      "dinner",    [300,350,400,450,500], 265, 12.0, 36.0,  7.5, 2.0,  3.0, 580),
    ("roasted_vegetables_eg", "dinner",    [200,250,300,350,400],  80,  2.5, 14.0,  2.0, 4.0,  6.0, 220),
    ("mashed_potatoes",       "dinner",    [200,250,300,350,400], 120,  2.0, 20.0,  4.0, 1.5,  1.5, 340),

    # ════════════════════════════════════════════════════════════════════════
    # EGYPTIAN SNACKS
    # ════════════════════════════════════════════════════════════════════════
    ("taameya",               "snack",     [ 50, 80,100,130,160], 280, 12.0, 28.0, 13.0, 5.0,  2.0, 420),
    ("koshary_snack",         "snack",     [150,200,250,300,350], 185,  6.0, 35.0,  2.5, 4.0,  2.5, 310),
    ("ful_sandwich_snack",    "snack",     [120,150,180,220,260], 220,  9.0, 32.0,  5.0, 6.0,  1.5, 420),
    ("feteer_eshta",          "snack",     [100,130,160,200,250], 320,  7.0, 38.0, 16.0, 1.0, 12.0, 180),
    ("basbousa",              "snack",     [ 60, 80,100,120,150], 360,  5.0, 58.0, 13.0, 1.5, 30.0, 120),
    ("konafa",                "snack",     [100,130,160,200,250], 380,  8.0, 52.0, 17.0, 1.0, 22.0, 180),
    ("om_ali",                "snack",     [150,200,250,300,350], 320,  8.0, 38.0, 15.0, 1.0, 18.0, 190),
    ("rice_pudding",          "snack",     [150,200,250,300,350], 130,  3.5, 24.0,  2.5, 0.2, 12.0,  55),
    ("roz_bel_laban",         "snack",     [150,200,250,300,350], 128,  3.5, 23.5,  2.5, 0.2, 12.0,  50),
    ("qatayef",               "snack",     [ 60, 80,100,120,150], 290,  7.0, 38.0, 13.0, 2.0, 12.0, 210),
    ("luqaimat",              "snack",     [ 60, 80,100,120,150], 340,  5.0, 48.0, 15.0, 1.5, 14.0, 150),
    ("pumpkin_seeds",         "snack",     [ 30, 50, 70,100,130], 559, 30.0, 11.0, 49.0, 6.0,  1.0,  18),
    ("sunflower_seeds",       "snack",     [ 30, 50, 70,100,130], 584, 21.0, 20.0, 51.0, 9.0,  2.5,   9),
    ("roasted_chickpeas",     "snack",     [ 40, 60, 80,100,130], 364, 19.0, 61.0,  6.0, 17.0, 11.0, 300),
    ("balila",                "snack",     [100,150,200,250,300], 165,  8.5, 27.0,  2.5, 7.0,  1.5, 280),
    ("salted_crackers",       "snack",     [ 30, 50, 70,100,130], 420,  8.0, 68.0, 12.0, 3.0,  2.0, 680),

    # ════════════════════════════════════════════════════════════════════════
    # EGYPTIAN DESSERTS
    # ════════════════════════════════════════════════════════════════════════
    ("umm_ali",               "dessert",   [150,200,250,300,350], 320,  8.0, 38.0, 15.0, 1.0, 18.0, 190),
    ("baklava_egyptian",      "dessert",   [ 60, 80,100,120,150], 430,  7.0, 50.0, 24.0, 2.0, 28.0, 140),
    ("konafa_dessert",        "dessert",   [100,130,160,200,250], 380,  8.0, 52.0, 17.0, 1.0, 22.0, 180),
    ("basbousa_dessert",      "dessert",   [ 80,100,120,150,200], 360,  5.0, 58.0, 13.0, 1.5, 30.0, 120),
    ("halawet_el_jibn",       "dessert",   [100,130,160,200,250], 310,  9.0, 42.0, 12.0, 0.5, 20.0, 190),
    ("muhalabia",             "dessert",   [150,200,250,300,350], 125,  3.0, 22.0,  3.0, 0.0, 14.0,  48),
    ("kazandibi",             "dessert",   [150,200,250,300,350], 165,  4.5, 28.0,  4.5, 0.0, 16.0,  60),

    # ════════════════════════════════════════════════════════════════════════
    # MORE INTERNATIONAL BREAKFAST
    # ════════════════════════════════════════════════════════════════════════
    ("eggs_florentine",       "breakfast", [200,250,300,350,400], 190, 13.0,  8.0, 12.0, 1.5,  2.0, 480),
    ("breakfast_quesadilla",  "breakfast", [150,200,250,300,350], 290, 14.0, 28.0, 13.0, 2.0,  2.0, 540),
    ("acai_bowl",             "breakfast", [250,300,350,400,500], 140,  3.0, 26.0,  4.0, 5.0, 14.0,  30),
    ("overnight_oats",        "breakfast", [200,250,300,350,400], 160,  6.0, 26.0,  4.5, 3.5,  6.0,  80),
    ("chia_pudding",          "breakfast", [150,200,250,300,350], 150,  5.0, 16.0,  7.5, 8.0,  4.0,  60),
    ("egg_white_omelette",    "breakfast", [150,200,250,300,350],  75, 14.0,  1.5,  1.5, 0.0,  1.0, 200),
    ("ricotta_toast",         "breakfast", [120,150,180,220,280], 245, 11.0, 26.0, 10.0, 1.5,  3.0, 320),
    ("mushroom_omelette",     "breakfast", [150,200,250,300,350], 135, 11.0,  3.5,  9.0, 1.0,  2.0, 310),
    ("smoked_salmon_bagel",   "breakfast", [150,200,250,300,350], 310, 20.0, 32.0, 10.0, 1.5,  4.0, 680),
    ("turkish_breakfast",     "breakfast", [250,300,350,400,500], 280, 16.0, 18.0, 16.0, 2.0,  4.0, 620),

    # ════════════════════════════════════════════════════════════════════════
    # MORE INTERNATIONAL LUNCH
    # ════════════════════════════════════════════════════════════════════════
    ("greek_wrap",            "lunch",     [200,250,300,350,400], 290, 18.0, 28.0, 11.0, 3.0,  4.0, 560),
    ("buddha_bowl",           "lunch",     [300,350,400,450,500], 310, 14.0, 38.0, 11.0, 7.0,  6.0, 420),
    ("poke_bowl",             "lunch",     [300,350,400,450,500], 290, 20.0, 36.0,  7.0, 3.0,  5.0, 480),
    ("chicken_caesar_wrap",   "lunch",     [200,250,300,350,400], 310, 22.0, 28.0, 12.0, 2.0,  3.0, 580),
    ("turkey_sandwich",       "lunch",     [180,220,260,300,360], 280, 22.0, 28.0,  8.0, 2.0,  4.0, 580),
    ("black_bean_soup",       "lunch",     [200,250,300,350,450], 132,  8.0, 24.0,  1.5, 8.0,  2.0, 460),
    ("minestrone_soup",       "lunch",     [200,250,300,350,450],  80,  4.0, 14.0,  1.5, 3.5,  4.0, 480),
    ("chicken_noodle_soup",   "lunch",     [200,250,300,350,450],  75,  6.5,  8.0,  1.5, 0.5,  1.5, 520),
    ("niçoise_salad",         "lunch",     [250,300,350,400,500], 185, 14.0, 12.0,  9.0, 3.5,  4.0, 420),
    ("mediterranean_bowl",    "lunch",     [300,350,400,450,500], 320, 12.0, 38.0, 13.0, 6.0,  5.0, 480),
    ("tofu_stir_fry",         "lunch",     [250,300,350,400,500], 175, 12.0, 16.0,  7.0, 3.0,  5.0, 560),
    ("shrimp_salad",          "lunch",     [200,250,300,350,400], 160, 18.0,  8.0,  6.0, 2.0,  3.0, 480),

    # ════════════════════════════════════════════════════════════════════════
    # MORE INTERNATIONAL DINNER
    # ════════════════════════════════════════════════════════════════════════
    ("chicken_tikka_masala",  "dinner",    [300,350,400,450,500], 210, 18.0, 10.0, 11.0, 2.0,  6.0, 580),
    ("butter_chicken",        "dinner",    [300,350,400,450,500], 230, 20.0, 10.0, 12.0, 1.5,  6.0, 540),
    ("lamb_tagine",           "dinner",    [300,350,400,450,500], 240, 20.0, 16.0, 11.0, 3.0,  7.0, 480),
    ("beef_bolognese",        "dinner",    [300,350,400,450,500], 210, 14.0, 20.0,  8.0, 2.0,  5.0, 520),
    ("grilled_sea_bass",      "dinner",    [150,200,250,300,350], 125, 24.0,  0.0,  3.0, 0.0,  0.0, 230),
    ("baked_tilapia",         "dinner",    [150,200,250,300,350], 128, 26.0,  0.0,  2.5, 0.0,  0.0, 190),
    ("chicken_stir_fry",      "dinner",    [300,350,400,450,500], 195, 20.0, 14.0,  6.5, 3.0,  5.0, 540),
    ("beef_with_broccoli",    "dinner",    [300,350,400,450,500], 220, 18.0, 14.0,  9.5, 2.5,  4.0, 580),
    ("turkey_meatballs",      "dinner",    [200,250,300,350,400], 195, 20.0,  8.0,  9.0, 0.5,  2.0, 480),
    ("poached_chicken",       "dinner",    [150,200,250,300,350], 150, 29.0,  0.0,  3.2, 0.0,  0.0, 180),
    ("sweet_potato_curry",    "dinner",    [300,350,400,450,500], 165,  4.0, 28.0,  5.0, 5.0,  8.0, 480),
    ("lemon_garlic_shrimp",   "dinner",    [200,250,300,350,400], 165, 22.0,  4.0,  7.0, 0.0,  1.0, 520),
    ("baked_chicken_thighs",  "dinner",    [200,250,300,350,400], 230, 26.0,  1.0, 13.0, 0.0,  0.5, 340),
    ("tuna_steak",            "dinner",    [150,200,250,300,350], 144, 30.0,  0.0,  2.5, 0.0,  0.0, 180),
    ("vegetable_stir_fry",    "dinner",    [250,300,350,400,500],  95,  3.5, 14.0,  3.0, 4.0,  6.0, 480),
    ("lentil_dahl",           "dinner",    [300,350,400,450,500], 145,  9.0, 24.0,  2.0, 7.0,  3.0, 420),

    # ════════════════════════════════════════════════════════════════════════
    # MORE INTERNATIONAL SNACKS
    # ════════════════════════════════════════════════════════════════════════
    ("greek_yogurt_parfait",  "snack",     [150,200,250,300,350], 130,  8.0, 18.0,  3.0, 1.0, 12.0,  55),
    ("apple_with_peanut_butter","snack",   [150,180,220,260,300], 195,  5.0, 24.0,  9.0, 4.0, 14.0,  80),
    ("trail_mix",             "snack",     [ 40, 60, 80,100,130], 480, 12.0, 48.0, 28.0, 5.0, 24.0,  90),
    ("popcorn",               "snack",     [ 30, 50, 70,100,130], 380,  9.0, 74.0,  4.5, 15.0, 0.5, 780),
    ("whole_grain_crackers",  "snack",     [ 30, 50, 70,100,130], 430, 10.0, 66.0, 14.0, 7.0,  3.0, 540),
    ("string_cheese",         "snack",     [ 30, 50, 70,100,150], 310, 24.0,  2.0, 22.0, 0.0,  0.5, 680),
    ("kiwi",                  "snack",     [ 80,100,120,150,200],  61,  1.1, 15.0,  0.5, 3.0,  9.0,   3),
    ("mango_slices",          "snack",     [100,130,160,200,250],  60,  0.8, 15.0,  0.4, 1.6, 14.0,   1),
    ("watermelon",            "snack",     [150,200,250,300,400],  30,  0.6,  7.5,  0.2, 0.4,  6.0,   1),
    ("pear",                  "snack",     [100,130,160,200,250],  57,  0.4, 15.0,  0.1, 3.1,  9.8,   1),
    ("grapes",                "snack",     [ 80,100,130,160,200],  69,  0.7, 18.0,  0.2, 0.9, 15.5,   2),
    ("cottage_cheese_fruit",  "snack",     [150,200,250,300,350], 120,  9.0, 10.0,  4.0, 0.5,  7.0, 280),
    ("hummus_pita",           "snack",     [100,130,160,200,250], 200,  6.5, 28.0,  7.0, 3.5,  2.0, 420),
    ("edamame_salted",        "snack",     [ 80,100,130,160,200], 122, 11.0,  9.0,  5.2, 5.2,  3.0, 430),

    # ════════════════════════════════════════════════════════════════════════
    # MORE INTERNATIONAL DESSERTS
    # ════════════════════════════════════════════════════════════════════════
    ("chocolate_brownie",     "dessert",   [ 60, 80,100,120,150], 420,  5.0, 54.0, 22.0, 2.0, 36.0, 200),
    ("fruit_tart",            "dessert",   [100,130,160,200,250], 280,  5.0, 36.0, 13.0, 1.5, 18.0, 140),
    ("mango_sorbet",          "dessert",   [100,130,160,200,250],  95,  0.5, 24.0,  0.2, 0.8, 20.0,   5),
    ("banana_ice_cream",      "dessert",   [100,130,160,200,250],  95,  1.0, 23.0,  0.5, 2.0, 14.0,   1),
    ("apple_crumble",         "dessert",   [150,180,220,260,300], 260,  2.5, 42.0, 10.0, 3.0, 24.0, 120),
    ("lemon_tart",            "dessert",   [100,130,160,200,250], 310,  4.5, 42.0, 14.0, 1.0, 28.0, 160),
    ("greek_yogurt_honey",    "dessert",   [150,200,250,300,350], 120,  8.0, 14.0,  3.5, 0.0, 12.0,  42),
]


# ── Helpers ───────────────────────────────────────────────────────────────────
def make_rows(label, meal_type, weights, cal100, p100, c100, f100, fi100, su100, na100):
    rows = []
    for w in weights:
        factor = w / 100
        rows.append({
            "label":           label,
            "meal_type":       meal_type,
            "weight":          w,
            "calories":        round(cal100 * factor),
            "protein":         round(p100  * factor, 1),
            "carbohydrates":   round(c100  * factor, 1),
            "fats":            round(f100  * factor, 1),
            "fiber":           round(fi100 * factor, 1),
            "sugars":          round(su100 * factor, 1),
            "sodium":          round(na100 * factor),
            "calorie_density": round(cal100, 1),
            "carbs":           round(c100  * factor, 1),
        })
    return rows


def main():
    print("=" * 60)
    print("NUTRIGEN — EXTENDED DATASET BUILDER")
    print("=" * 60)

    # ── Locate input file (same folder as this script) ────────────────────────
    script_dir = os.path.dirname(os.path.abspath(__file__))
    src = os.path.join(script_dir, "processed_meals.csv")

    if not os.path.exists(src):
        print(f"\n\u274c File not found: {src}")
        print("   Put processed_meals.csv in the same folder as this script:")
        print(f"   {script_dir}\\")
        print("       build_dataset.py")
        print("       processed_meals.csv   <-- must be here")
        return

    df_old = pd.read_csv(src)
    print(f"\n[1/4] Loaded base dataset: {df_old.label.nunique()} foods, {len(df_old)} rows")

    # Build new food rows
    new_rows = []
    for food in NEW_FOODS:
        label, meal_type, weights, cal, p, c, f, fi, su, na = food
        new_rows.extend(make_rows(label, meal_type, weights, cal, p, c, f, fi, su, na))

    df_new = pd.DataFrame(new_rows)
    print(f"[2/4] Built {len(NEW_FOODS)} new foods → {len(df_new)} rows")

    # Count by type
    print("      New foods by meal_type:")
    for mt, cnt in df_new.groupby("meal_type").label.nunique().items():
        print(f"        {mt:<12}: {cnt}")

    # Combine
    cols = ["label","meal_type","weight","calories","protein","carbohydrates",
            "fats","fiber","sugars","sodium","calorie_density","carbs"]
    for col in cols:
        if col not in df_old.columns:
            df_old[col] = 0

    df_combined = pd.concat([df_old[cols], df_new[cols]], ignore_index=True)

    # Remove any accidental duplicates (keep first)
    df_combined = df_combined.drop_duplicates(subset=["label","weight"], keep="first")

    # Rebuild label_encoded
    labels_sorted = sorted(df_combined["label"].unique())
    df_combined["label_encoded"] = df_combined["label"].map(
        {lbl: i for i, lbl in enumerate(labels_sorted)}
    )

    print(f"\n[3/4] Combined dataset: {df_combined.label.nunique()} unique foods, {len(df_combined)} rows")
    print("      Final distribution by meal_type:")
    for mt, cnt in df_combined.groupby("meal_type").label.nunique().items():
        foods = sorted(df_combined[df_combined.meal_type==mt].label.unique().tolist())
        print(f"        {mt:<12}: {cnt} foods")

    # Save — output goes to the same folder as the input file
    out_dir = script_dir
    out_processed = os.path.join(out_dir, "processed_meals.csv")
    out_nutrition  = os.path.join(out_dir, "nutrition.csv")
    df_combined.to_csv(out_processed, index=False)
    df_combined.to_csv(out_nutrition,  index=False)
    print(f"\n[4/4] Saved:")
    print(f"       {out_processed}")
    print(f"       {out_nutrition}")

    # Sample verification
    print("\n--- Egyptian sample: foul_baladi ---")
    print(df_combined[df_combined.label=="foul_baladi"].to_string(index=False))
    print("\n--- Egyptian sample: koshari_large ---")
    print(df_combined[df_combined.label=="koshari_large"][["label","meal_type","weight","calories","protein","carbohydrates","fats","fiber"]].to_string(index=False))
    print("\n--- Egyptian sample: konafa ---")
    print(df_combined[df_combined.label=="konafa"][["label","meal_type","weight","calories","protein","carbohydrates","fats","sugars"]].to_string(index=False))

    print("\n" + "=" * 60)
    print("DONE!")
    print("=" * 60)


if __name__ == "__main__":
    main()