"""
NutriGen AI — Meal Plan Generator
==================================
Generates a full-day meal plan (3–5 meals + snacks).
Each main meal contains 1–3 food items from processed_meals.csv.

Works with ANY version of processed_meals.csv:
  - New CSV (with meal_type column)  → uses the column directly
  - Old CSV (no meal_type column)    → falls back to built-in name map
"""

import pandas as pd
import numpy as np
import random
from typing import List, Dict, Optional, Any

from disease_profiles import merge_profiles, GLUTEN_MEALS

FOOD_MEAL_TYPE: Dict[str, str] = {
    # ── BREAKFAST ──────────────────────────────────────────────────────────────
    "omelette":              "breakfast",
    "cheese_omelette":       "breakfast",
    "vegetable_omelette":    "breakfast",
    "mushroom_omelette":     "breakfast",
    "egg_white_omelette":    "breakfast",
    "scrambled_eggs":        "breakfast",
    "fried_eggs":            "breakfast",
    "boiled_eggs":           "breakfast",
    "hard_boiled_egg":       "breakfast",
    "eggs_benedict":         "breakfast",
    "eggs_with_tomato":      "breakfast",
    "eggs_with_pastrami":    "breakfast",
    "eggs_with_sucuk":       "breakfast",
    "eggs_florentine":       "breakfast",
    "shakshuka":             "breakfast",
    "huevos_rancheros":      "breakfast",
    "breakfast_burrito":     "breakfast",
    "breakfast_quesadilla":  "breakfast",
    "french_toast":          "breakfast",
    "pancakes":              "breakfast",
    "croque_madame":         "breakfast",
    "turkish_breakfast":     "breakfast",
    "smoked_salmon_bagel":   "breakfast",
    "ricotta_toast":         "breakfast",
    "avocado_toast":         "breakfast",
    "whole_wheat_toast":     "breakfast",
    "white_toast":           "breakfast",
    "peanut_butter_toast":   "breakfast",
    "cream_cheese_bagel":    "breakfast",
    "aish_baladi":           "breakfast",
    "aish_fino":             "breakfast",
    "feteer_meshaltet":      "breakfast",
    "kaak":                  "breakfast",
    "foul_medames":          "breakfast",
    "foul_baladi":           "breakfast",
    "foul_with_olive_oil":   "breakfast",
    "foul_with_tomato":      "breakfast",
    "foul_with_cumin":       "breakfast",
    "ful_with_eggs":         "breakfast",
    "labneh_with_bread":     "breakfast",
    "labneh_zaatar":         "breakfast",
    "gebna_beyda":           "breakfast",
    "gebna_romy":            "breakfast",
    "tahini_with_honey":     "breakfast",
    "halawa":                "breakfast",
    "tea_with_milk":         "breakfast",
    "sahlab":                "breakfast",
    "greek_yogurt":          "breakfast",
    "yogurt_with_fruit":     "breakfast",
    "cottage_cheese":        "breakfast",
    "oatmeal":               "breakfast",
    "oatmeal_with_honey":    "breakfast",
    "overnight_oats":        "breakfast",
    "granola":               "breakfast",
    "granola_with_milk":     "breakfast",
    "cereal_with_milk":      "breakfast",
    "smoothie_bowl":         "breakfast",
    "acai_bowl":             "breakfast",
    "protein_smoothie":      "breakfast",
    "chia_pudding":          "breakfast",
    "milk":                  "breakfast",
    "banana":                "breakfast",
    "apple":                 "breakfast",
    "mixed_fruit_bowl":      "breakfast",

    # ── SNACK ──────────────────────────────────────────────────────────────────
    "hummus":                "snack",
    "guacamole":             "snack",
    "edamame":               "snack",
    "edamame_salted":        "snack",
    "deviled_eggs":          "snack",
    "bruschetta":            "snack",
    "spring_rolls":          "snack",
    "garlic_bread":          "snack",
    "miso_soup":             "snack",
    "Hot and Sour Soup":     "snack",
    "seaweed_salad":         "snack",
    "beet_salad":            "snack",
    "samosa":                "snack",
    "gyoza":                 "snack",
    "dumplings":             "snack",
    "takoyaki":              "snack",
    "oysters":               "snack",
    "escargots":             "snack",
    "cheese_plate":          "snack",
    "nachos":                "snack",
    "onion_rings":           "snack",
    "french_fries":          "snack",
    "fried_calamari":        "snack",
    "mixed_nuts":            "snack",
    "almonds":               "snack",
    "peanuts":               "snack",
    "rice_cakes":            "snack",
    "crackers_with_cheese":  "snack",
    "protein_bar":           "snack",
    "energy_bar":            "snack",
    "dark_chocolate":        "snack",
    "fruit_salad":           "snack",
    "carrot_sticks_hummus":  "snack",
    "celery_peanut_butter":  "snack",
    "cheese_slice":          "snack",
    "cucumber_slices":       "snack",
    "dates":                 "snack",
    "orange":                "snack",
    "banana_snack":          "snack",
    "toast_with_jam":        "snack",
    "labneh_dip":            "snack",
    "taameya":               "snack",
    "koshary_snack":         "snack",
    "ful_sandwich_snack":    "snack",
    "feteer_eshta":          "snack",
    "basbousa":              "snack",
    "konafa":                "snack",
    "om_ali":                "snack",
    "rice_pudding":          "snack",
    "roz_bel_laban":         "snack",
    "qatayef":               "snack",
    "luqaimat":              "snack",
    "pumpkin_seeds":         "snack",
    "sunflower_seeds":       "snack",
    "roasted_chickpeas":     "snack",
    "balila":                "snack",
    "salted_crackers":       "snack",
    "greek_yogurt_parfait":  "snack",
    "apple_with_peanut_butter": "snack",
    "trail_mix":             "snack",
    "popcorn":               "snack",
    "whole_grain_crackers":  "snack",
    "string_cheese":         "snack",
    "kiwi":                  "snack",
    "mango_slices":          "snack",
    "watermelon":            "snack",
    "pear":                  "snack",
    "grapes":                "snack",
    "cottage_cheese_fruit":  "snack",
    "hummus_pita":           "snack",

    # ── LUNCH ──────────────────────────────────────────────────────────────────
    "caesar_salad":          "lunch",
    "greek_salad":           "lunch",
    "caprese_salad":         "lunch",
    "club_sandwich":         "lunch",
    "pulled_pork_sandwich":  "lunch",
    "hamburger":             "lunch",
    "hot_dog":               "lunch",
    "tacos":                 "lunch",
    "chicken_quesadilla":    "lunch",
    "sushi":                 "lunch",
    "pho":                   "lunch",
    "ramen":                 "lunch",
    "pad_thai":              "lunch",
    "bibimbap":              "lunch",
    "falafel":               "lunch",
    "ceviche":               "lunch",
    "tuna_tartare":          "lunch",
    "fried_rice":            "lunch",
    "beef_carpaccio":        "lunch",
    "beef_tartare":          "lunch",
    "sashimi":               "lunch",
    "Grilled Cheese":        "lunch",
    "Macaroni and Cheese":   "lunch",
    "Lobster Roll":          "lunch",
    "Fish and Chips":        "lunch",
    "grilled_chicken_salad": "lunch",
    "tuna_salad":            "lunch",
    "chicken_sandwich":      "lunch",
    "veggie_wrap":           "lunch",
    "lentil_soup":           "lunch",
    "tomato_soup":           "lunch",
    "pasta_salad":           "lunch",
    "quinoa_bowl":           "lunch",
    "rice_and_beans":        "lunch",
    "grilled_veggie_bowl":   "lunch",
    "egg_salad_sandwich":    "lunch",
    "chicken_rice_bowl":     "lunch",
    "shawarma":              "lunch",
    "koshary":               "lunch",
    "kushari":               "lunch",
    "ful_sandwich":          "lunch",
    "mixed_grain_salad":     "lunch",
    "egyptian_rice":         "lunch",
    "rice_with_vermicelli":  "lunch",
    "rice_with_lentils":     "lunch",
    "fattah":                "lunch",
    "hawawshi":              "lunch",
    "kofta_with_rice":       "lunch",
    "grilled_kofta_sandwich":"lunch",
    "liver_sandwich":        "lunch",
    "hamam_mashwi":          "lunch",
    "roasted_duck":          "lunch",
    "grilled_quail":         "lunch",
    "bamya_with_meat":       "lunch",
    "mulukhiyah_soup":       "lunch",
    "stuffed_vine_leaves":   "lunch",
    "koshari_large":         "lunch",
    "pasta_bechamel":        "lunch",
    "macarona_bashamel":     "lunch",
    "lentil_soup_egyptian":  "lunch",
    "shorbet_ads":           "lunch",
    "shorbet_khadar":        "lunch",
    "salata_baladi":         "lunch",
    "fattoush":              "lunch",
    "tahini_salad":          "lunch",
    "greek_wrap":            "lunch",
    "buddha_bowl":           "lunch",
    "poke_bowl":             "lunch",
    "chicken_caesar_wrap":   "lunch",
    "turkey_sandwich":       "lunch",
    "black_bean_soup":       "lunch",
    "minestrone_soup":       "lunch",
    "chicken_noodle_soup":   "lunch",
    "niçoise_salad":         "lunch",
    "mediterranean_bowl":    "lunch",
    "tofu_stir_fry":         "lunch",
    "shrimp_salad":          "lunch",

    # ── DINNER ─────────────────────────────────────────────────────────────────
    "steak":                 "dinner",
    "filet_mignon":          "dinner",
    "prime_rib":             "dinner",
    "baby_back_ribs":        "dinner",
    "pork_chop":             "dinner",
    "peking_duck":           "dinner",
    "foie_gras":             "dinner",
    "grilled_salmon":        "dinner",
    "chicken_curry":         "dinner",
    "chicken_wings":         "dinner",
    "lasagna":               "dinner",
    "spaghetti_bolognese":   "dinner",
    "spaghetti_carbonara":   "dinner",
    "paella":                "dinner",
    "risotto":               "dinner",
    "ravioli":               "dinner",
    "gnocchi":               "dinner",
    "pizza":                 "dinner",
    "Shrimp and Grits":      "dinner",
    "crab_cakes":            "dinner",
    "scallops":              "dinner",
    "mussels":               "dinner",
    "clam_chowder":          "dinner",
    "lobster_bisque":        "dinner",
    "french_onion_soup":     "dinner",
    "grilled_chicken_breast":"dinner",
    "baked_salmon":          "dinner",
    "beef_stew":             "dinner",
    "roast_chicken":         "dinner",
    "grilled_fish":          "dinner",
    "baked_potato":          "dinner",
    "steamed_broccoli":      "dinner",
    "brown_rice":            "dinner",
    "white_rice":            "dinner",
    "mixed_vegetables":      "dinner",
    "chicken_with_rice":     "dinner",
    "grilled_shrimp":        "dinner",
    "beef_kebab":            "dinner",
    "stuffed_peppers":       "dinner",
    "lemon_herb_chicken":    "dinner",
    "baked_cod":             "dinner",
    "lamb_chops":            "dinner",
    "vegetable_curry":       "dinner",
    "pasta_with_tomato":     "dinner",
    "grilled_turkey":        "dinner",
    "molokhia_with_chicken": "dinner",
    "mahshi":                "dinner",
    "grilled_kofta":         "dinner",
    "oven_baked_chicken":    "dinner",
    "grilled_fish_baladi":   "dinner",
    "sayadeya":              "dinner",
    "semak_mashwi":          "dinner",
    "chicken_hawawshi":      "dinner",
    "fatta_rice_bread":      "dinner",
    "roasted_vegetables_eg": "dinner",
    "mashed_potatoes":       "dinner",
    "chicken_tikka_masala":  "dinner",
    "butter_chicken":        "dinner",
    "lamb_tagine":           "dinner",
    "beef_bolognese":        "dinner",
    "grilled_sea_bass":      "dinner",
    "baked_tilapia":         "dinner",
    "chicken_stir_fry":      "dinner",
    "beef_with_broccoli":    "dinner",
    "turkey_meatballs":      "dinner",
    "poached_chicken":       "dinner",
    "sweet_potato_curry":    "dinner",
    "lemon_garlic_shrimp":   "dinner",
    "baked_chicken_thighs":  "dinner",
    "tuna_steak":            "dinner",
    "vegetable_stir_fry":    "dinner",
    "lentil_dahl":           "dinner",

    # ── DESSERT ────────────────────────────────────────────────────────────────
    "cheesecake":            "dessert",
    "chocolate_cake":        "dessert",
    "carrot_cake":           "dessert",
    "red_velvet_cake":       "dessert",
    "tiramisu":              "dessert",
    "creme_brulee":          "dessert",
    "panna_cotta":           "dessert",
    "chocolate_mousse":      "dessert",
    "bread_pudding":         "dessert",
    "strawberry_shortcake":  "dessert",
    "cannoli":               "dessert",
    "churros":               "dessert",
    "beignets":              "dessert",
    "donuts":                "dessert",
    "Cupcakes":              "dessert",
    "macarons":              "dessert",
    "baklava":               "dessert",
    "apple_pie":             "dessert",
    "frozen_yogurt":         "dessert",
    "ice_cream":             "dessert",
    "waffles":               "dessert",
    "umm_ali":               "dessert",
    "baklava_egyptian":      "dessert",
    "konafa_dessert":        "dessert",
    "basbousa_dessert":      "dessert",
    "halawet_el_jibn":       "dessert",
    "muhalabia":             "dessert",
    "kazandibi":             "dessert",
    "chocolate_brownie":     "dessert",
    "fruit_tart":            "dessert",
    "mango_sorbet":          "dessert",
    "banana_ice_cream":      "dessert",
    "apple_crumble":         "dessert",
    "lemon_tart":            "dessert",
    "greek_yogurt_honey":    "dessert",
}

# ── Slot → which meal_type values are allowed ─────────────────────────────────
SLOT_TYPES: Dict[str, List[str]] = {
    "breakfast":       ["breakfast"],
    "morning_snack":   ["snack"],
    "lunch":           ["lunch", "any"],
    "afternoon_snack": ["snack", "dessert"],
    "dinner":          ["dinner", "any"],
    "dessert":         ["dessert"],
}

# Day plan structures
# ── Logical max items per slot ────────────────────────────────────────────────
# Breakfast:    max 2 (e.g. eggs + toast, oatmeal + fruit)
# Snacks:       max 1 (single item — that is what a snack is)
# Lunch/Dinner: max 3 (protein + grain + vegetable/salad)
# These are HARD LIMITS regardless of calorie target.
# If a meal's calorie target can't be reached within these limits,
# the gap-fill loop adds food in rounds, never exceeding the slot's hard max.
SLOT_MAX_ITEMS: Dict[str, int] = {
    "breakfast":       2,
    "morning_snack":   1,
    "lunch":           3,
    "afternoon_snack": 1,
    "dinner":          3,
    "dessert":         1,
    "any":             2,
}

PLAN_STRUCTURES = {
    "low": [      # < 1 600 kcal — 3 meals, no snacks
        {"name": "Breakfast",       "type": "breakfast", "pct": 0.25, "items": (1, 2)},
        {"name": "Lunch",           "type": "lunch",     "pct": 0.35, "items": (2, 3)},
        {"name": "Dinner",          "type": "dinner",    "pct": 0.40, "items": (2, 3)},
    ],
    "medium": [   # 1 600–2 200 kcal — 4 meals (adds afternoon snack)
        {"name": "Breakfast",       "type": "breakfast",       "pct": 0.25, "items": (1, 2)},
        {"name": "Lunch",           "type": "lunch",           "pct": 0.30, "items": (2, 3)},
        {"name": "Afternoon Snack", "type": "afternoon_snack", "pct": 0.10, "items": (1, 1)},
        {"name": "Dinner",          "type": "dinner",          "pct": 0.35, "items": (2, 3)},
    ],
    "high": [     # > 2 200 kcal — 5 meals (adds both snacks)
        {"name": "Breakfast",       "type": "breakfast",       "pct": 0.20, "items": (1, 2)},
        {"name": "Morning Snack",   "type": "morning_snack",   "pct": 0.10, "items": (1, 1)},
        {"name": "Lunch",           "type": "lunch",           "pct": 0.25, "items": (2, 3)},
        {"name": "Afternoon Snack", "type": "afternoon_snack", "pct": 0.10, "items": (1, 1)},
        {"name": "Dinner",          "type": "dinner",          "pct": 0.35, "items": (2, 3)},
    ],
}

# Acceptable calorie window per meal: ±10% of slot target
# Healthy users: the system tries hard to stay within this window.
# Medical users: safety caps take priority — a lower total is accepted.
CALORIE_TOLERANCE = 0.10   # ±10%


# ── Food category map — prevents same-type foods in one meal ──────────────────
FOOD_CATEGORIES: Dict[str, List[str]] = {
    "soup":       ["soup", "shorbet", "bisque", "chowder", "mulukhiyah", "molokhia"],
    "rice":       ["rice", "koshary", "koshari", "kushari", "fattah", "paella",
                   "risotto", "fried_rice"],
    "chicken":    ["chicken", "hamam", "quail", "turkey", "peking", "roast_chicken",
                   "poached_chicken"],
    "eggs":       ["egg", "omelette", "shakshuka", "huevos"],
    "bread":      ["toast", "aish", "bread", "kaak", "feteer", "bagel", "sandwich",
                   "wrap", "quesadilla", "burrito", "hawawshi"],
    "salad":      ["_salad", "fattoush", "salata_baladi"],
    "fish":       ["fish", "salmon", "tuna", "cod", "tilapia", "sea_bass", "semak",
                   "sayadeya", "shrimp", "scallop", "mussel", "oyster", "crab",
                   "lobster", "calamari", "sashimi"],
    "beef":       ["beef", "steak", "kofta", "kebab", "ribs", "prime_rib",
                   "meatball", "bolognese", "tartare", "carpaccio", "liver"],
    "lamb":       ["lamb", "tagine"],
    "pasta":      ["pasta", "spaghetti", "lasagna", "ravioli", "gnocchi",
                   "macarona", "noodle", "pad_thai", "pho", "ramen"],
    "oats":       ["oat", "granola", "cereal", "overnight"],
    "yogurt":     ["yogurt", "labneh"],
    "beans":      ["bean", "lentil", "ful", "foul", "dal", "dahl", "chickpea",
                   "balila", "edamame"],
    "nuts":       ["almond", "peanut", "mixed_nuts", "trail_mix"],
    "potato":     ["potato", "fries", "chips", "poutine"],
    "cake":       ["cake", "brownie", "muffin", "cupcake", "baklava", "basbousa",
                   "konafa", "qatayef"],
    "ice":        ["ice_cream", "frozen_yogurt", "sorbet"],
    "chocolate":  ["chocolate", "tiramisu", "mousse"],
    "curry":      ["curry", "tikka", "butter_chicken", "masala"],
    "vegetables": ["steamed_broccoli", "mixed_vegetables", "roasted_vegetables_eg",
                   "vegetable_stir_fry"],
}


def _food_category(name: str) -> Optional[str]:
    """Return the category key for a food name, or None if uncategorised."""
    n = name.lower()
    for cat, keywords in FOOD_CATEGORIES.items():
        for kw in keywords:
            # For keywords starting with _ use substring match on internal part
            if kw.startswith("_"):
                if kw[1:] in n:
                    return cat
            else:
                # Exact word/phrase match: keyword must appear as whole token
                if kw == n or n.startswith(kw + "_") or n.endswith("_" + kw) \
                        or ("_" + kw + "_") in n or n == kw:
                    return cat
    return None


# ── Ingredient families — prevent overlapping core ingredients in one meal ──
# If food A is in the meal, no other food that shares a family key is allowed.
# Keys are single-word ingredient identifiers; values are keywords that imply
# that ingredient is present in a dish.
INGREDIENT_FAMILIES: Dict[str, List[str]] = {
    "milk":    ["milk", "sahlab", "cereal_with_milk", "granola_with_milk",
                "latte", "cappuccino", "dairy"],
    "chicken": ["chicken", "hamam", "poached_chicken", "roast_chicken",
                "butter_chicken", "chicken_tikka", "chicken_stir_fry",
                "chicken_hawawshi", "chicken_curry", "chicken_with_rice",
                "oven_baked_chicken", "lemon_herb_chicken"],
    "egg":     ["egg", "omelette", "shakshuka", "huevos", "frittat"],
    "rice":    ["rice", "fried_rice", "koshary", "kushari", "koshari",
                "fattah", "paella", "risotto", "sayadeya"],
    "lentil":  ["lentil", "ads", "dal", "dahl", "shorbet_ads"],
    "tuna":    ["tuna"],
    "salmon":  ["salmon"],
    "beef":    ["beef", "kofta", "kebab", "steak", "meatball", "bolognese",
                "hawawshi"],
    "lamb":    ["lamb", "tagine"],
    "potato":  ["potato", "mashed_potato"],
    "pasta":   ["pasta", "spaghetti", "lasagna", "macarona", "noodle"],
    "oat":     ["oat", "granola", "overnight_oats"],
    "foul":    ["foul", "ful"],
    "yogurt":  ["yogurt", "labneh"],
}

def _ingredient_families(name: str) -> set:
    """Return the set of ingredient family keys present in a food name."""
    n = name.lower()
    families = set()
    for family, keywords in INGREDIENT_FAMILIES.items():
        if any(kw in n for kw in keywords):
            families.add(family)
    return families


class MealPlanGenerator:
    """Generates a personalised, disease-aware, slot-appropriate meal plan."""

    def __init__(self, csv_path: str = "processed_meals.csv"):
        self._load_data(csv_path)

    # ── Data loading ──────────────────────────────────────────────────────────
    def _load_data(self, csv_path: str):
        # ── Load full CSV (kept intact for system integrity) ──────────────────
        df_full = pd.read_csv(csv_path)
        df_full.columns = df_full.columns.str.strip().str.lower()

        # ── STRICT SLICE: only rows at index ≥ 492 are used ──────────────────
        # Rows 0–491 remain in processed_meals.csv but are NEVER used for
        # plan generation, swaps, or any food selection. This is the single
        # source-of-truth isolation boundary.
        df = df_full.iloc[492:].reset_index(drop=True).copy()

        # Capture allowed label set from this slice
        _label_col_raw = "label" if "label" in df.columns else "name"
        self._priority_labels = set(df[_label_col_raw].unique())
        self._priority_foods  = self._priority_labels
        print(f"   Loaded processed_meals.csv: using rows 492+ only "
              f"({len(df)} rows, {len(self._priority_labels)} unique foods)")

        if "label" in df.columns:
            df = df.rename(columns={"label": "name"})

        # Meal-type lookup from the post-492 slice only
        if "meal_type" in df.columns:
            csv_type_map = df.groupby("name")["meal_type"].first().to_dict()
        else:
            csv_type_map = {}

        # Numeric columns only
        str_cols = {"name", "meal_type"}
        numeric  = [c for c in df.columns if c not in str_cols]
        for col in numeric:
            df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0)

        self.meals = df.groupby("name")[numeric].mean().reset_index().round(1)

        def resolve_type(name):
            csv_val = csv_type_map.get(name, "any")
            if csv_val and csv_val != "any":
                return csv_val
            return FOOD_MEAL_TYPE.get(name, "any")

        self.meals["meal_type"] = self.meals["name"].apply(resolve_type)
        self.meals["priority"]  = 1  # all foods in this pool are priority

        # ── Build per-100g nutrient table ─────────────────────────────────────
        # Use the SMALLEST serving row for each food — most accurate baseline.
        # This table is used to calculate exact grams for any calorie target.
        per100_rows = []
        for name, group in df.groupby("name"):
            smallest = group.sort_values("weight").iloc[0]
            w = float(smallest["weight"])
            if w <= 0:
                continue
            per100_rows.append({
                "name":     name,
                "cal100":   round(float(smallest.get("calories",      0)) / w * 100, 3),
                "prot100":  round(float(smallest.get("protein",       0)) / w * 100, 3),
                "carb100":  round(float(smallest.get("carbohydrates", 0)) / w * 100, 3),
                "fat100":   round(float(smallest.get("fats",          0)) / w * 100, 3),
                "fiber100": round(float(smallest.get("fiber",         0)) / w * 100, 3),
                "sugar100": round(float(smallest.get("sugars",        0)) / w * 100, 3),
                "sodium100":round(float(smallest.get("sodium",        0)) / w * 100, 3),
                "min_w":    float(group["weight"].min()),
                "max_w":    float(group["weight"].max()),
            })
        self._per100 = {r["name"]: r for r in per100_rows}

        # ── cap_calories: calories each food actually delivers at its portion cap ──
        # This is what the food will ACTUALLY contribute in a plan after _format_food
        # applies the 200g (or specific) cap. Used for accurate calorie-window filtering.
        def _cap_cal(name):
            p100 = self._per100.get(name)
            if not p100 or p100["cal100"] <= 0:
                return self.meals.loc[self.meals["name"] == name, "calories"].values[0] \
                       if name in self.meals["name"].values else 0
            cap = self._get_cap(name)
            return round(p100["cal100"] * cap / 100, 1)

        self.meals["cap_calories"] = self.meals["name"].apply(_cap_cal)

        # Load health_score from CSV if available, else compute on the fly
        if "health_score" in df.columns:
            hs_map = df.groupby("name")["health_score"].mean().round(1).to_dict()
            self.meals["health_score"] = self.meals["name"].map(hs_map).fillna(3.0)
        else:
            # Compute from nutrients
            def _hs(row):
                s = 5.0
                if row.get("sodium",0)   > 800:  s -= 1.5
                elif row.get("sodium",0) > 500:  s -= 0.5
                if row.get("sugars",0)   > 25:   s -= 1.0
                elif row.get("sugars",0) > 15:   s -= 0.5
                if row.get("fats",0)     > 35:   s -= 1.0
                elif row.get("fats",0)   > 22:   s -= 0.25
                if row.get("calories",0) > 700:  s -= 0.5
                if row.get("protein",0)  > 20:   s += 0.5
                if row.get("fiber",0)    > 3:    s += 0.5
                return round(max(1.0, min(5.0, s)), 1)
            self.meals["health_score"] = self.meals.apply(_hs, axis=1)

        # Log coverage
        n_any = (self.meals["meal_type"] == "any").sum()
        total  = len(self.meals)
        print(f"   Meal type assigned: {total - n_any}/{total} foods tagged "
              f"({n_any} untagged → 'any')")
    def _apply_disease_filter(self, df: pd.DataFrame,
                               constraints: Dict[str, Any]) -> pd.DataFrame:
        """
        Filter foods based on disease thresholds.

        Uses PER-100G values (from self._per100) — NOT pool averages.
        This is the nutritionally correct basis because:
          - Pool averages are inflated by large serving sizes
          - Per-100g reflects the actual food density
          - Regardless of portion served, a low-carb-density food stays low-carb

        Also checks at a REALISTIC serving (300g for mains, 150g for snacks)
        to catch foods like koshary that look fine per 100g but are always
        served in large carb-heavy portions.
        """
        if not constraints:
            return df

        thresholds = constraints.get("thresholds", {})
        if not thresholds and not constraints.get("gluten_free", False):
            return df

        keep = []
        for _, row in df.iterrows():
            name = row["name"]
            p100 = self._per100.get(name)
            if not p100:
                keep.append(True)
                continue

            passed = True

            for key, limit in thresholds.items():
                if key.startswith("max_"):
                    col = key[4:]
                    # Map nutrient column name to per-100g key
                    p100_key = {
                        "sugars":        "sugar100",
                        "carbohydrates": "carb100",
                        "sodium":        "sodium100",
                        "protein":       "prot100",
                        "fats":          "fat100",
                        "fiber":         "fiber100",
                        "calories":      "cal100",
                    }.get(col)

                    if p100_key and p100_key in p100:
                        val_per100 = p100[p100_key]

                        # Check 1: per-100g density check
                        # Scale limit to per-100g basis using a reference serving
                        # Reference: typical meal 250g, snack 100g
                        meal_type = str(row.get("meal_type", "any"))
                        ref_g = 100 if meal_type in ("snack", "dessert") else 250

                        # The amount of this nutrient in ref_g serving
                        val_at_ref = val_per100 * (ref_g / 100)

                        # For fat: use realistic portion check rather than per-100g density
                        # (salmon is heart-healthy despite higher fat density)
                        if col == "fats":
                            realistic_g = max(p100["min_w"], 150)  # minimum realistic serving
                            val_at_realistic = val_per100 * (realistic_g / 100)
                            if val_at_realistic > limit:
                                passed = False
                                break
                        # For carbs and sugars (critical for diabetes):
                        # Use the REALISTIC minimum serving (smallest in dataset)
                        elif col in ("carbohydrates", "sugars"):
                            realistic_g = max(p100["min_w"], ref_g)
                            val_at_realistic = val_per100 * (realistic_g / 100)
                            if val_at_realistic > limit:
                                passed = False
                                break
                        else:
                            # For sodium/fat: use per-100g check (density-based)
                            # Allow if the food is low enough density
                            # even if a large serving would exceed the limit
                            if val_per100 > (limit / ref_g * 100):
                                passed = False
                                break

                elif key.startswith("min_"):
                    col = key[4:]
                    p100_key = {"protein": "prot100", "fiber": "fiber100"}.get(col)
                    if p100_key and p100_key in p100:
                        if p100[p100_key] < float(key[4:]) / 2.5:
                            passed = False
                            break

            keep.append(passed)

        filtered = df[[k for k, _ in zip(keep, range(len(df)))]
                      if isinstance(keep[0], bool) else df.index]

        # Use boolean mask properly
        mask = pd.Series(keep, index=df.index)

        # Celiac / gluten-free
        if constraints.get("gluten_free", False):
            glow = {n.lower() for n in GLUTEN_MEALS}
            mask &= ~df["name"].str.lower().isin(glow)

        filtered = df[mask]

        # Safety: if fewer than 8 foods survive, relax to sodium-only
        if len(filtered) < 8:
            fallback_mask = pd.Series([True] * len(df), index=df.index)
            if "max_sodium" in thresholds:
                limit = thresholds["max_sodium"]
                for i, (_, row) in enumerate(df.iterrows()):
                    p100 = self._per100.get(row["name"])
                    if p100 and p100["sodium100"] > (limit / 2.5 * 100):
                        fallback_mask.iloc[i] = False
            if constraints.get("gluten_free", False):
                glow = {n.lower() for n in GLUTEN_MEALS}
                fallback_mask &= ~df["name"].str.lower().isin(glow)
            filtered = df[fallback_mask]

        return filtered
    # ── Slot-aware candidate selection ────────────────────────────────────────
    def _get_candidates(self, pool: pd.DataFrame, slot_type: str,
                        exclude: List[str],
                        cal_min: float, cal_max: float,
                        prefer_foods: Optional[List[str]] = None) -> pd.DataFrame:
        """
        Return foods that:
          1. Match the slot meal_type
          2. Are not excluded
          3. Fit the calorie window
        Priority foods (row 493+) are always sorted first within each group.
        prefer_foods (disease-specific) are boosted to the very top.
        """
        allowed_types = set(SLOT_TYPES.get(slot_type, ["any"]))

        df = pool[~pool["name"].isin(exclude)].copy()

        # Slot filter
        slot_pool = df[df["meal_type"].isin(allowed_types)]

        # ── Calorie window using cap_calories (actual served calories at 200g cap) ──
        # Using pool 'calories' (avg of 5 servings) gives wrong results because
        # _format_food caps at 200g, so avg-calories can be much higher than served.
        cal_col = "cap_calories" if "cap_calories" in slot_pool.columns else "calories"

        in_cal = slot_pool[slot_pool[cal_col].between(cal_min, cal_max)]
        if not in_cal.empty:
            candidates = in_cal
        elif not slot_pool.empty:
            candidates = slot_pool
        else:
            fallback = df[df[cal_col].between(cal_min * 0.5, cal_max * 1.5)]
            if slot_type == "breakfast":
                fallback = fallback[~fallback["meal_type"].isin(["dinner", "dessert"])]
            candidates = fallback if not fallback.empty else df

        # ── Boost: prefer_foods (disease-specific) go first ───────────────
        if prefer_foods:
            pf_set = set(prefer_foods)
            candidates = candidates.copy()
            candidates["_pf"] = candidates["name"].isin(pf_set).astype(int)
        else:
            candidates = candidates.copy()
            candidates["_pf"] = 0

        # ── Sort: prefer_foods first, then priority (row 493+), then rest ──
        candidates = candidates.sort_values(
            ["_pf", "priority"],
            ascending=[False, False]
        )
        # Keep _pf so _pick_items can use it for secondary sorting
        # It will be dropped before the food is added to the plan

        return candidates

    # ── Item picking ──────────────────────────────────────────────────────────
    def _pick_items(self, pool: pd.DataFrame, slot_type: str,
                    slot_calories: float, max_items: int,
                    used_names: List[str], goal: str,
                    prefer_nutrient: Optional[str],
                    prefer_direction: str,
                    meal_thresholds: Optional[Dict] = None,
                    prefer_foods: Optional[List[str]] = None,
                    has_disease: bool = False) -> List[Dict]:
        """
        Greedy calorie-targeting item picker.

        Strategy
        --------
        Pick items one at a time. After each pick, check how far the cumulative
        meal calories are from the slot target. Keep adding items until:
          (a) within ±CALORIE_TOLERANCE of the target — done (✅)
          (b) max_items reached — done (accept the shortfall)
          (c) no valid candidate exists — done
          (d) [disease users only] next item would breach a threshold — stop safely

        Each item is picked from a calorie window centred on the *remaining* gap,
        so later items are deliberately small sides rather than full dishes.

        Duplication guards
        ------------------
        - Category dedup: no two foods from the same food category (soup+soup)
        - Ingredient-family dedup: no two foods sharing a core ingredient (chicken+chicken_stir_fry)
        """
        picked:   List[Dict] = []
        local_used  = list(used_names)
        used_cats:  set = set()
        used_fams:  set = set()

        # Running meal nutrient totals (for disease threshold checking)
        meal_running: Dict[str, float] = {
            "sugar": 0.0, "carbs": 0.0, "sodium": 0.0,
            "fats":  0.0, "calories": 0.0, "protein": 0.0,
        }
        NUTR_MAP = {
            "sugar": "sugar100", "carbs": "carb100", "sodium": "sodium100",
            "fats":  "fat100",   "calories": "cal100",  "protein": "prot100",
        }

        tol_lo = slot_calories * (1 - CALORIE_TOLERANCE)   # acceptable lower bound
        tol_hi = slot_calories * (1 + CALORIE_TOLERANCE)   # acceptable upper bound

        for i in range(max_items):
            current_cal = sum(float(f.get("cap_calories", f.get("calories", 0))) 
                              for f in picked)
            remaining   = slot_calories - current_cal

            # Already within tolerance — stop
            if current_cal >= tol_lo:
                break

            # What calorie window should the next item come from?
            items_left = max_items - i
            if items_left <= 0:
                break

            if i == 0:
                # First item: aim for the bulk of the slot
                # For multi-item slots (lunch/dinner): aim for 65% to leave room for a side
                # For single-item slots (snacks, low-cal breakfast): aim for full slot
                if max_items >= 3:
                    target_share = remaining * 0.65  # leave room for side + veg
                elif max_items == 2:
                    target_share = remaining * 0.75
                else:
                    target_share = remaining  # single item fills everything
            else:
                # Subsequent items: split remaining evenly
                target_share = remaining / items_left

            # Window: ±65% of target_share (generous to avoid missing foods)
            tol = max(target_share * 0.65, 80)
            lo  = max(40, target_share - tol)
            hi  = target_share + tol

            candidates = self._get_candidates(
                pool, slot_type, local_used, lo, hi, prefer_foods=prefer_foods
            )
            if candidates.empty:
                break

            # ── Disease budget check ──────────────────────────────────────
            if meal_thresholds:
                def _fits_budget(name, _ts=target_share):
                    p100 = self._per100.get(name)
                    if not p100 or p100["cal100"] <= 0:
                        return True
                    est_g = min(_ts / p100["cal100"] * 100, self._get_cap(name))
                    est_g = max(30, est_g)
                    f = est_g / 100
                    for nutr, limit in meal_thresholds.items():
                        pk = NUTR_MAP.get(nutr)
                        if pk and meal_running.get(nutr, 0) + p100.get(pk, 0) * f > limit:
                            return False
                    return True

                safe = candidates[candidates["name"].apply(_fits_budget)]
                if not safe.empty:
                    candidates = safe
                elif i > 0 and has_disease:
                    # Disease user — stop adding items rather than breach threshold
                    break

            # ── Category dedup ────────────────────────────────────────────
            if used_cats:
                no_cat_dup = candidates[candidates["name"].apply(
                    lambda n: _food_category(n) is None
                              or _food_category(n) not in used_cats
                )]
                if not no_cat_dup.empty:
                    candidates = no_cat_dup
                else:
                    break   # no valid item without category clash — stop

            # ── Ingredient family dedup ───────────────────────────────────
            if used_fams:
                no_fam_dup = candidates[candidates["name"].apply(
                    lambda n: _ingredient_families(n).isdisjoint(used_fams)
                )]
                if not no_fam_dup.empty:
                    candidates = no_fam_dup
                # soft rule: if nothing left, skip filter (don't break)

            # ── Sort ──────────────────────────────────────────────────────
            has_pf = "_pf" in candidates.columns
            cal_col_c = "cap_calories" if "cap_calories" in candidates.columns else "calories"

            # Remaining gap relative to tolerance — if large, prefer calorie-dense
            still_far = (slot_calories - sum(float(f.get("cap_calories", f.get("calories",0)))
                                             for f in picked)) > slot_calories * CALORIE_TOLERANCE

            # For snack slots (1 item) or precise matches: sort by proximity
            if max_items == 1 or slot_type in ("morning_snack", "afternoon_snack"):
                candidates = candidates.copy()
                candidates["_prox"] = abs(candidates[cal_col_c] - target_share)
                sort_c = ["_prox"]
                sort_a = [True]
                if prefer_nutrient and prefer_nutrient in candidates.columns:
                    sort_c = ["_prox", prefer_nutrient]
                    sort_a = [True, prefer_direction == "asc"]
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            elif prefer_nutrient and prefer_nutrient in candidates.columns:
                sort_c = (["_pf", "priority", prefer_nutrient] if has_pf else [prefer_nutrient])
                sort_a = ([False, False, prefer_direction == "asc"] if has_pf else [prefer_direction == "asc"])
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            elif goal == "lose_weight":
                # Weight loss: prefer lower-calorie foods BUT if we're still far
                # from the slot target, prioritise foods that deliver more at their cap
                if still_far and i == 0:
                    # First item with a big gap: pick the highest cap_calories food
                    # to ensure we can actually fill the slot within 2-3 items
                    sort_c = (["_pf", "priority", cal_col_c] if has_pf else [cal_col_c])
                    sort_a = ([False, False, False] if has_pf else [False])
                else:
                    # Otherwise: prefer lower calories (weight loss logic)
                    sort_c = (["_pf", "priority", cal_col_c, "protein"] if has_pf else [cal_col_c, "protein"])
                    sort_a = ([False, False, True, False] if has_pf else [True, False])
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            elif goal in ("gain_weight", "build_muscle") or still_far:
                # When we need more calories: prefer denser foods first
                sort_c = (["_pf", "priority", cal_col_c] if has_pf else [cal_col_c])
                sort_a = ([False, False, False] if has_pf else [False])
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            elif "health_score" in candidates.columns:
                sort_c = (["_pf", "priority", "health_score", cal_col_c] if has_pf
                          else ["health_score", cal_col_c])
                sort_a = ([False, False, False, False] if has_pf else [False, False])
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            else:
                sort_c = (["_pf", "priority"] if has_pf else ["priority"])
                sort_a = ([False, False] if has_pf else [False])
                candidates = candidates.sort_values(sort_c, ascending=sort_a)

            # Pick from top-5 candidates with seeded randomness for variety
            # (prevents same food every seed while still respecting priority order)
            top_n = min(5, len(candidates))
            top_candidates = candidates.head(top_n)
            chosen = top_candidates.sample(1).iloc[0].to_dict()
            chosen.pop("_pf", None)
            picked.append(chosen)
            local_used.append(chosen["name"])
            used_names.append(chosen["name"])

            # Update running totals
            p100 = self._per100.get(chosen["name"])
            if p100 and p100["cal100"] > 0:
                est_g = min(target_share / p100["cal100"] * 100, self._get_cap(chosen["name"]))
                est_g = max(30, est_g)
                f = est_g / 100
                for nutr, pk in NUTR_MAP.items():
                    meal_running[nutr] = meal_running.get(nutr, 0) + p100.get(pk, 0) * f

            # Track dedup state
            cat = _food_category(chosen["name"])
            if cat:
                used_cats.add(cat)
            used_fams |= _ingredient_families(chosen["name"])

        return picked

    # ── Macro totals ──────────────────────────────────────────────────────────
    @staticmethod
    def _macro_totals(items: List[Dict]) -> Dict:
        def g(item, *keys):
            for k in keys:
                v = item.get(k)
                if v is not None:
                    return float(v)
            return 0.0
        cal   = sum(g(i, "calories")                          for i in items)
        prot  = sum(g(i, "protein_g",       "protein")       for i in items)
        carbs = sum(g(i, "carbohydrates_g", "carbohydrates") for i in items)
        fats  = sum(g(i, "fats_g",          "fats")          for i in items)
        fiber = sum(g(i, "fiber_g",         "fiber")         for i in items)
        sugar = sum(g(i, "sugars_g",        "sugars")        for i in items)
        sodium= sum(g(i, "sodium_mg",       "sodium")        for i in items)
        return {
            "calories":        round(cal,    1),
            "protein_g":       round(prot,   1),
            "carbohydrates_g": round(carbs,  1),
            "fats_g":          round(fats,   1),
            "fiber_g":         round(fiber,  1),
            "sugars_g":        round(sugar,  1),
            "sodium_mg":       round(sodium, 1),
        }

    # ── Main generate ─────────────────────────────────────────────────────────
    def generate(self, daily_calories: float, bmr: float,
                 goal: str = "maintain_weight",
                 disease_ids: Optional[List[str]] = None,
                 lean_mass_kg: Optional[float] = None,
                 body_fat_pct: Optional[float] = None,
                 gender: str = "male",
                 followup_score: Optional[int] = None,
                 seed: Optional[int] = None) -> Dict:
        """
        Automatic food quality enforcement based on:
          1. Body fat % + goal  (always active — no user action needed)
          2. Disease obesity    (always active)
          3. Follow-up score    (active after a bad day)

        The strictest rule wins.

        Body fat rules
        --------------
          lose_weight + obese BF        → min score 4.0  (excellent only)
          lose_weight (any BF)          → min score 3.5  (excellent + good)
          obese BF (any goal)           → min score 3.5
          overweight BF + maintain      → min score 3.0
          build_muscle                  → min score 3.0
          disease obesity               → min score 4.0
          otherwise                     → no restriction

        Follow-up rules
        ---------------
          score < 50  → min score 3.5
          score 50-70 → min score 3.0
          score > 70  → no restriction
        """
        if seed is not None:
            random.seed(seed)
            np.random.seed(seed)

        disease_ids = disease_ids or []
        constraints = merge_profiles(disease_ids) if disease_ids else {}
        adjusted_calories = daily_calories * constraints.get("calorie_adjust", 1.0)

        # ── 1. Body condition quality floor ──────────────────────────────────
        body_min_score = 0.0
        body_reason    = "normal"

        # Disease obesity is strictest
        if "obesity" in disease_ids:
            body_min_score = 4.0
            body_reason    = "obesity_disease"
        else:
            # Classify body fat
            is_obese = False
            is_overweight = False
            if body_fat_pct:
                if gender == "male":
                    is_obese      = body_fat_pct >= 25
                    is_overweight = body_fat_pct >= 18
                else:
                    is_obese      = body_fat_pct >= 32
                    is_overweight = body_fat_pct >= 25

            if goal == "lose_weight":
                if is_obese:
                    body_min_score = 4.0
                    body_reason    = "lose_weight+obese"
                else:
                    body_min_score = 3.5
                    body_reason    = "lose_weight"
            elif is_obese:
                body_min_score = 3.5
                body_reason    = "obese_body_fat"
            elif is_overweight and goal == "maintain_weight":
                body_min_score = 3.0
                body_reason    = "overweight+maintain"
            elif goal == "build_muscle":
                body_min_score = 3.0
                body_reason    = "build_muscle"

        # ── 2. Follow-up quality floor ────────────────────────────────────────
        fu_min_score = 0.0
        health_mode  = "normal"
        if followup_score is not None:
            if followup_score < 50:
                fu_min_score = 3.5
                health_mode  = "recovery"
            elif followup_score < 70:
                fu_min_score = 3.0
                health_mode  = "careful"

        # ── 3. Take strictest rule ────────────────────────────────────────────
        min_health_score = max(body_min_score, fu_min_score)

        # Global floor: this is a nutrition app — never serve score < 3.5
        # even in normal mode. Score 3.0-3.4 foods stay in dataset but
        # only appear if explicitly selected by user for a specific reason.
        min_health_score = max(min_health_score, 3.5)

        # health_mode label for UI
        if min_health_score >= 4.0:
            health_mode = "strict"     # excellent foods only
        elif min_health_score >= 3.5:
            if health_mode != "recovery":
                health_mode = "quality"    # excellent + good foods
        elif min_health_score >= 3.0:
            if health_mode not in ("careful", "recovery"):
                health_mode = "balanced"   # no junk

        # Macro targets
        disease_macro = constraints.get("macro_targets")
        if disease_macro:
            macro_targets = disease_macro
        elif lean_mass_kg and lean_mass_kg > 0:
            PROTEIN_PER_KG = {
                "lose_weight": 2.2, "maintain_weight": 1.8,
                "gain_weight": 2.0, "build_muscle": 2.4,
            }
            prot_per_kg = PROTEIN_PER_KG.get(goal, 1.8)
            protein_cal = lean_mass_kg * prot_per_kg * 4
            fat_pct     = 0.25 if (body_fat_pct or 20) < 15 else 0.30
            fat_cal     = adjusted_calories * fat_pct
            carb_cal    = max(adjusted_calories - protein_cal - fat_cal, 0)
            total       = max(adjusted_calories, 1)
            macro_targets = {
                "protein": round(protein_cal / total, 3),
                "carbs":   round(carb_cal    / total, 3),
                "fat":     round(fat_cal     / total, 3),
            }
        else:
            macro_targets = {"protein": 0.30, "carbs": 0.40, "fat": 0.30}

        prefer_nutrient  = constraints.get("prefer_nutrient")
        prefer_direction = constraints.get("prefer_direction", "asc")
        prefer_foods     = constraints.get("prefer_foods", [])

        # ── Build meal-level thresholds from disease constraints ──────────────
        # These are checked cumulatively per meal — not just per food.
        # Maps disease threshold key → internal running-total key + per-meal limit.
        # Limits are slightly looser than individual-food limits to allow
        # realistic multi-item meals (e.g. protein + side dish).
        meal_thresholds: Optional[Dict] = None
        if disease_ids and constraints.get("thresholds"):
            mt: Dict[str, float] = {}
            thresh = constraints["thresholds"]
            if "max_carbohydrates" in thresh:
                mt["carbs"]    = thresh["max_carbohydrates"]
            if "max_sugars" in thresh:
                mt["sugar"]    = thresh["max_sugars"]
            if "max_sodium" in thresh:
                mt["sodium"]   = thresh["max_sodium"]
            if "max_fats" in thresh:
                mt["fats"]     = thresh["max_fats"]
            if "max_protein" in thresh:
                mt["protein"]  = thresh["max_protein"]
            if "max_calories" in thresh:
                mt["calories"] = thresh["max_calories"]
            if mt:
                meal_thresholds = mt

        # Build disease-safe pool
        safe_pool = self._apply_disease_filter(self.meals, constraints)

        # Apply health score minimum
        if min_health_score > 0 and "health_score" in safe_pool.columns:
            health_filtered = safe_pool[safe_pool["health_score"] >= min_health_score]
            if len(health_filtered) >= 20:
                safe_pool = health_filtered

        # Choose plan structure
        if adjusted_calories < 1600:
            structure_key = "low"
        elif adjusted_calories <= 2200:
            structure_key = "medium"
        else:
            structure_key = "high"

        structure  = PLAN_STRUCTURES[structure_key]
        used_names: List[str] = []
        plan_meals = []

        # If disease has a per-meal calorie cap, apply it to every slot
        disease_cal_cap = constraints.get("thresholds", {}).get("max_calories")

        for slot in structure:
            slot_cal  = adjusted_calories * slot["pct"]
            if disease_cal_cap:
                slot_cal = min(slot_cal, disease_cal_cap)

            # Max items from plan structure — hard logical ceiling per meal type
            max_items = slot["items"][1]   # e.g. breakfast=(1,2) → max 2

            # Disease threshold dict
            effective_meal_thresholds = dict(meal_thresholds) if meal_thresholds else {}
            if disease_cal_cap:
                effective_meal_thresholds["calories"] = disease_cal_cap

            # ── Step 1: Pick primary items ────────────────────────────────
            items = self._pick_items(
                pool=safe_pool, slot_type=slot["type"],
                slot_calories=slot_cal, max_items=max_items,
                used_names=used_names, goal=goal,
                prefer_nutrient=prefer_nutrient,
                prefer_direction=prefer_direction,
                meal_thresholds=effective_meal_thresholds or None,
                prefer_foods=prefer_foods,
                has_disease=bool(disease_ids),
            )

            if not items:
                fallback = safe_pool[~safe_pool["name"].isin(used_names)]
                if fallback.empty:
                    fallback = self.meals[~self.meals["name"].isin(used_names)]
                if not fallback.empty:
                    item = fallback.sample(1).iloc[0].to_dict()
                    items = [item]
                    used_names.append(item["name"])

            # ── Step 2: Format each food at an INDEPENDENT calorie target ─
            # Instead of proportional share (which shrinks portions), give
            # each food its own calorie share based on its pool calories.
            total_pool_cal = sum(float(f.get("calories", 0)) for f in items)
            total_pool_cal = max(total_pool_cal, 1)

            formatted_foods = []
            for f in items:
                # Each food gets a share of the slot proportional to its
                # pool calories, capped at its individual 200g limit.
                food_share = slot_cal * (float(f.get("calories", 0)) / total_pool_cal)
                fmt = self._format_food(f, slot_calories=food_share)
                formatted_foods.append(fmt)

            # ── Step 3: Calorie-gap filler (±10% tolerance window) ────────
            # If the formatted meal is short of the target by > 10%, add
            # extra foods one at a time, each formatted at its own calorie
            # target (= min(remaining_gap, food's max_cap_calories)).
            #
            # Hard limits:
            #   - Never exceed SLOT_MAX_ITEMS[slot_type] total foods
            #   - For medical users: stop if the addition would violate
            #     any disease threshold (accept the lower calorie total)
            #   - No category or ingredient-family overlap

            slot_hard_max    = SLOT_MAX_ITEMS.get(slot["type"], 3)
            tolerance_lo     = slot_cal * (1 - CALORIE_TOLERANCE)   # 90% of target
            is_disease_plan  = bool(disease_ids and effective_meal_thresholds)

            FILL_NUTR_MAP = {
                "sugar":    "sugars_g",
                "carbs":    "carbohydrates_g",
                "sodium":   "sodium_mg",
                "fats":     "fats_g",
                "protein":  "protein_g",
                "calories": "calories",
            }

            while len(formatted_foods) < slot_hard_max:
                current_cal = sum(float(f.get("calories", 0)) for f in formatted_foods)
                gap = slot_cal - current_cal

                # Within ±10% → done
                if current_cal >= tolerance_lo:
                    break

                # Nothing to fill
                if gap <= 50:
                    break

                # Build exclusion / overlap sets from current meal
                meal_names    = [f["name"] for f in formatted_foods]
                meal_cats     = set()
                meal_families = set()
                for f in formatted_foods:
                    c = _food_category(f["name"])
                    if c: meal_cats.add(c)
                    meal_families |= _ingredient_families(f["name"])

                # Look for candidates fitting the gap (±40% window)
                gap_lo = max(50, gap * 0.40)
                gap_hi = gap * 1.40

                side_cands = self._get_candidates(
                    safe_pool, slot["type"],
                    meal_names + used_names,
                    gap_lo, gap_hi, prefer_foods=[]
                )

                # Widen window if nothing found
                if side_cands.empty:
                    side_cands = self._get_candidates(
                        safe_pool, slot["type"],
                        meal_names + used_names,
                        50, slot_cal * 0.60, prefer_foods=[]
                    )

                if side_cands.empty:
                    break   # can't find anything — accept shortfall

                # Apply category / ingredient family filter (soft — don't break if empty)
                if meal_cats:
                    nc = side_cands[side_cands["name"].apply(
                        lambda n: _food_category(n) is None
                                  or _food_category(n) not in meal_cats)]
                    if not nc.empty:
                        side_cands = nc

                if meal_families:
                    nf = side_cands[side_cands["name"].apply(
                        lambda n: _ingredient_families(n).isdisjoint(meal_families))]
                    if not nf.empty:
                        side_cands = nf

                # Sort: best health score first, closest to gap second
                if "health_score" in side_cands.columns:
                    side_cands = side_cands.copy()
                    side_cands["_gd"] = abs(side_cands["calories"] - gap)
                    side_cands = side_cands.sort_values(
                        ["health_score", "_gd"], ascending=[False, True])

                side_raw = side_cands.iloc[0].to_dict()
                side_raw.pop("_pf", None)
                side_raw.pop("_gd", None)

                # Format the filler food at its OWN calorie target
                p100s = self._per100.get(side_raw["name"])
                if p100s and p100s["cal100"] > 0:
                    cap_g      = self._get_cap(side_raw["name"])
                    cap_kcal   = p100s["cal100"] * cap_g / 100  # max kcal at cap
                    food_tgt   = min(gap, cap_kcal)
                    side_fmt   = self._format_food(side_raw, slot_calories=food_tgt)
                else:
                    side_fmt   = self._format_food(side_raw, slot_calories=gap * 0.80)

                # ── Disease pre-check before adding ──────────────────────
                if is_disease_plan:
                    would_violate = False
                    for nutr, limit in effective_meal_thresholds.items():
                        field = FILL_NUTR_MAP.get(nutr)
                        if not field: continue
                        curr = sum(float(f.get(field, 0)) for f in formatted_foods)
                        add  = float(side_fmt.get(field, 0))
                        if curr + add > limit * 1.02:
                            would_violate = True
                            break
                    if would_violate:
                        break   # safety first: accept the lower calorie total

                formatted_foods.append(side_fmt)
                used_names.append(side_raw["name"])

            # ── Post-format disease safety check ──────────────────────────
            if effective_meal_thresholds and formatted_foods:
                NUTRIENT_KEYS = {
                    "sugar":    "sugars_g",
                    "carbs":    "carbohydrates_g",
                    "sodium":   "sodium_mg",
                    "fats":     "fats_g",
                    "protein":  "protein_g",
                    "calories": "calories",
                }
                P100_MAP = {
                    "sugars_g":        "sugar100",
                    "carbohydrates_g": "carb100",
                    "sodium_mg":       "sodium100",
                    "fats_g":          "fat100",
                    "protein_g":       "prot100",
                    "calories":        "cal100",
                }

                def meal_total_val(foods, key):
                    return sum(float(f.get(key, 0)) for f in foods)

                for nutr, limit in effective_meal_thresholds.items():
                    served_key = NUTRIENT_KEYS.get(nutr)
                    if not served_key:
                        continue
                    total_val = meal_total_val(formatted_foods, served_key)
                    if total_val <= limit * 1.02:
                        continue

                    if len(formatted_foods) > 1:
                        # Remove the food contributing most to the violation
                        worst_idx = max(
                            range(len(formatted_foods)),
                            key=lambda i: float(formatted_foods[i].get(served_key, 0))
                        )
                        remaining_foods = [f for i, f in enumerate(formatted_foods)
                                           if i != worst_idx]
                        if meal_total_val(remaining_foods, served_key) <= limit * 1.02:
                            worst_name = formatted_foods[worst_idx]["name"]
                            formatted_foods = remaining_foods
                            if worst_name in used_names:
                                used_names.remove(worst_name)
                    else:
                        # Single food — scale down serving to fit limit
                        food = formatted_foods[0]
                        p100 = self._per100.get(food["name"])
                        p100_k = P100_MAP.get(served_key)
                        if p100 and p100_k and p100.get(p100_k, 0) > 0:
                            max_safe_g = round((limit / (p100[p100_k] / 100)) / 5) * 5
                            max_safe_g = max(30, max_safe_g)
                            if max_safe_g < food.get("serving_g", 0):
                                safe_cal = p100["cal100"] * max_safe_g / 100
                                formatted_foods = [self._format_food(
                                    {k: v for k, v in food.items()},
                                    slot_calories=safe_cal
                                )]

            # Build per-meal safety indicators for disease UI
            meal_totals = self._macro_totals(formatted_foods)
            meal_safety = {}
            if constraints and constraints.get("controlled_nutrients"):
                SERVED_MAP = {
                    "sugars_g":        "sugars_g",
                    "carbohydrates_g": "carbohydrates_g",
                    "sodium_mg":       "sodium_mg",
                    "fats_g":          "fats_g",
                    "protein_g":       "protein_g",
                    "fiber_g":         "fiber_g",
                    "calories":        "calories",
                }
                for nutr_key, info in constraints["controlled_nutrients"].items():
                    served_key = SERVED_MAP.get(nutr_key, nutr_key)
                    val   = meal_totals.get(served_key, 0)
                    limit = info["limit"]
                    meal_safety[nutr_key] = {
                        "label":   info["label"],
                        "icon":    info["icon"],
                        "unit":    info["unit"],
                        "value":   round(val, 1),
                        "limit":   limit,
                        "safe":    val <= limit * 1.02,
                        "pct":     round(val / limit * 100, 1),
                    }

            plan_meals.append({
                "meal_name":       slot["name"],
                "meal_type":       slot["type"],
                "target_calories": round(slot_cal, 1),
                "foods":           formatted_foods,
                "totals":          meal_totals,
                "safety":          meal_safety,
            })

        # Daily totals
        daily_totals = self._macro_totals(
            [f for meal in plan_meals for f in meal["foods"]])
        cal = max(daily_totals["calories"], 1)
        daily_totals["protein_pct"]  = round(daily_totals["protein_g"]       * 4 / cal * 100, 1)
        daily_totals["carbs_pct"]    = round(daily_totals["carbohydrates_g"] * 4 / cal * 100, 1)
        daily_totals["fats_pct"]     = round(daily_totals["fats_g"]          * 9 / cal * 100, 1)

        target_protein_g = adjusted_calories * macro_targets["protein"] / 4
        target_carbs_g   = adjusted_calories * macro_targets["carbs"]   / 4
        target_fat_g     = adjusted_calories * macro_targets["fat"]     / 9
        daily_totals["protein_target_g"] = round(target_protein_g, 1)
        daily_totals["carbs_target_g"]   = round(target_carbs_g,   1)
        daily_totals["fat_target_g"]     = round(target_fat_g,     1)
        daily_totals["protein_coverage"] = round(daily_totals["protein_g"] / max(target_protein_g, 1) * 100, 1)
        daily_totals["carbs_coverage"]   = round(daily_totals["carbohydrates_g"] / max(target_carbs_g, 1) * 100, 1)
        daily_totals["fat_coverage"]     = round(daily_totals["fats_g"] / max(target_fat_g, 1) * 100, 1)

        disease_info = None
        if disease_ids:
            disease_info = {
                "disease_ids":        disease_ids,
                "display_names":      constraints.get("display_names", []),
                "calorie_adjust":     constraints.get("calorie_adjust", 1.0),
                "thresholds_applied": constraints.get("thresholds", {}),
                "gluten_free":        constraints.get("gluten_free", False),
                "safe_pool_size":     len(safe_pool),
                "warnings":           constraints.get("warnings", []),
            }

        return {
            "meals":        plan_meals,
            "daily_totals": daily_totals,
            "meta": {
                "original_calories":  round(daily_calories, 1),
                "adjusted_calories":  round(adjusted_calories, 1),
                "bmr":                round(bmr, 1),
                "lean_mass_kg":       round(lean_mass_kg, 1) if lean_mass_kg else None,
                "body_fat_pct":       round(body_fat_pct, 1) if body_fat_pct else None,
                "macro_targets":      macro_targets,
                "goal":               goal,
                "plan_type":          structure_key,
                "meal_count":         len(plan_meals),
                "total_food_items":   sum(len(m["foods"]) for m in plan_meals),
                "diseases_active":    bool(disease_ids),
                "health_mode":        health_mode,
                "min_health_score":   min_health_score,
                "followup_score":     followup_score,
                "body_reason":        body_reason,
                "disease_cal_cap":    disease_cal_cap,
                "meal_thresholds":    meal_thresholds or {},
            },
            "disease_info": disease_info,
        }

    # ── Serving size helpers ──────────────────────────────────────────────────
    @staticmethod
    def _serving_label(name: str, grams: float) -> str:
        """Convert grams to a natural human-readable serving description."""
        n = name.lower()

        # Whole-unit foods — show number of pieces
        WHOLE_UNITS = [
            (["boiled_eggs", "fried_eggs", "hard_boiled_egg", "deviled_eggs"], 50,  "egg"),
            (["egg"],                                                           50,  "egg"),
            (["banana", "apple", "orange", "pear", "kiwi"],                    120, "piece"),
            (["dates"],                                                         8,   "date"),
        ]
        for names, unit_g, unit_label in WHOLE_UNITS:
            if any(kw in n for kw in names):
                pieces = grams / unit_g
                p = round(pieces)
                if p < 1:
                    p = 1
                s = "s" if p > 1 else ""
                return f"{grams}g ({p} {unit_label}{s})"

        # Volume-based foods — show cups/tablespoons
        if any(kw in n for kw in ["rice", "oat", "lentil", "bean", "quinoa", "koshary", "koshari"]):
            cups = grams / 200   # 1 cup cooked ≈ 200g
            if cups >= 0.9:
                c = round(cups, 1)
                return f"{grams}g ({c} cup{'s' if c > 1.1 else ''})"
            return f"{grams}g (½ cup)"

        if any(kw in n for kw in ["hummus", "labneh", "guacamole", "tahini", "peanut_butter"]):
            tbsp = grams / 15
            t = round(tbsp)
            if t < 1: t = 1
            return f"{grams}g ({t} tbsp)"

        if any(kw in n for kw in ["milk", "smoothie", "protein_smoothie", "sahlab"]):
            ml = grams  # density ≈ 1g/ml
            return f"{int(ml)} ml"

        if any(kw in n for kw in ["soup", "shorbet", "bisque", "chowder", "mulukhiyah"]):
            return f"{grams}g (1 bowl)" if grams >= 200 else f"{grams}g (1 cup)"

        # Proteins — show as piece/portion
        if any(kw in n for kw in ["chicken", "salmon", "fish", "beef", "lamb",
                                   "steak", "turkey", "tuna", "cod", "tilapia"]):
            if grams <= 100:  return f"{grams}g (small piece)"
            if grams <= 180:  return f"{grams}g (1 piece)"
            if grams <= 280:  return f"{grams}g (1 large piece)"
            return f"{grams}g ({round(grams/180, 1)} pieces)"

        # Toast / bread
        if any(kw in n for kw in ["toast", "bread", "aish"]):
            slices = round(grams / 30)
            if slices < 1: slices = 1
            return f"{grams}g ({slices} slice{'s' if slices > 1 else ''})"

        # Nuts / seeds — show handfuls
        if any(kw in n for kw in ["nut", "almond", "peanut", "seed", "trail"]):
            handfuls = grams / 30
            h = round(handfuls, 1)
            if h <= 1: return f"{grams}g (1 handful)"
            return f"{grams}g ({h} handfuls)"

        # Salads / vegetables
        if any(kw in n for kw in ["salad", "vegetable", "broccoli", "fattoush", "baladi"]):
            if grams >= 300: return f"{grams}g (large bowl)"
            if grams >= 180: return f"{grams}g (medium bowl)"
            return f"{grams}g (small bowl)"

        # Generic by portion size
        if grams <= 50:   return f"{grams}g (small portion)"
        if grams <= 100:  return f"{grams}g (1 serving)"
        if grams <= 200:  return f"{grams}g (medium serving)"
        if grams <= 350:  return f"{grams}g (large serving)"
        return f"{grams}g (full plate)"

    # ── Per-food portion caps ─────────────────────────────────────────────────
    # Global hard max: 200g for any solid food.
    # Keywords matched against food name (lowercase); first match wins.
    # More-specific keywords MUST come before their substrings.
    GLOBAL_MAX_G: int = 200   # default cap for sides, snacks, breakfast items

    PORTION_CAPS = {
        # Very concentrated / small items
        "peanut_butter":  40,
        "dark_chocolate": 40,
        "trail_mix":      60,
        "halawa":         40,
        "honey":          30,
        "dates":          50,
        # Eggs (3 max)
        "omelette":      150,
        "shakshuka":     200,
        "egg":           150,
        # Breads / dough
        "toast":          90,
        "feteer":        150,
        "aish":          120,
        "kaak":           70,
        "bread":          90,
        # Nuts / seeds
        "almond":         60,
        "peanut":         60,
        "seed":           60,
        "nut":            60,
        # Spreads / dips
        "hummus":         90,
        "labneh":         90,
        "guacamole":      90,
        "tahini":         60,
        # Dairy
        "cottage_cheese": 200,
        "yogurt":         200,
        "gebna":           70,
        "cheese":          70,
        # Sweets / desserts
        "chocolate":       50,
        "basbousa":        80,
        "konafa":         100,
        "brownie":         60,
        "tart":            80,
        "sorbet":         150,
        # Cereal
        "granola":        100,
        "cereal":         100,
        # Fruits (1 piece)
        "banana":         150,
        "apple":          200,
        "orange":         180,
        "pear":           180,
        "kiwi":           120,
        # Liquids / drinks — hard 200ml cap
        "smoothie":       200,
        "sahlab":         200,
        "milk":           200,
        # Soups — 200g = 1 small bowl
        "mulukhiyah":     200,
        "shorbet":        200,
        "bisque":         200,
        "chowder":        200,
        "soup":           200,
        # Low-density sides
        "cucumber":       200,
        "salata_baladi":  200,
        "mixed_vegetables": 200,
        # Main proteins — 250g (realistic plate portion for a main dish)
        # This allows dinner to hit 700+ kcal with 3 items
        "grilled_chicken_breast": 250,
        "roast_chicken":    250,
        "poached_chicken":  250,
        "baked_chicken":    250,
        "oven_baked_chicken": 250,
        "chicken_stir_fry": 250,
        "chicken_tikka":    250,
        "butter_chicken":   250,
        "chicken_hawawshi": 250,
        "grilled_turkey":   250,
        "turkey_meatballs": 250,
        "baked_salmon":     200,
        "grilled_salmon":   200,
        "grilled_fish":     200,
        "baked_cod":        200,
        "baked_tilapia":    200,
        "grilled_sea_bass": 200,
        "tuna_steak":       200,
        # Grains — 200g realistic bowl
        "brown_rice":       200,
        "white_rice":       200,
        "egyptian_rice":    200,
        "pasta":            200,
        "spaghetti":        200,
        "baked_potato":     200,
        "mashed_potatoes":  200,
        # Combined one-dish meals — 250g (they're complete meals)
        "chicken_with_rice": 250,
        "koshary":           250,
        "koshari_large":     250,
        "kushari":           250,
        "fattah":            250,
        "molokhia_with_chicken": 250,
        "bamya_with_meat":   250,
        "stuffed_vine_leaves": 250,
        "lamb_tagine":       250,
        "beef_stew":         250,
        "beef_bolognese":    250,
        "vegetable_curry":   250,
        "sweet_potato_curry": 250,
        "chicken_tikka_masala": 250,
        "lentil_dahl":       250,
        "grilled_kofta":     200,
        "beef_kebab":        200,
        "stuffed_peppers":   250,
        "mahshi":            250,
        "sayadeya":          250,
        "grilled_kofta_sandwich": 200,
    }

    def _get_cap(self, name: str) -> int:
        """Return the max-gram cap for a food name. Global cap = 200g."""
        n = name.lower()
        for keyword, cap in self.PORTION_CAPS.items():
            if keyword in n:
                return cap
        return self.GLOBAL_MAX_G

    def _format_food(self, item: Dict, slot_calories: Optional[float] = None) -> Dict:
        """
        Format a food dict for API output.
        Calculates EXACT grams based on the slot calorie target,
        then recalculates all macros from those exact grams.
        """
        name = item.get("name", "Unknown")
        p100 = self._per100.get(name)

        if p100 and p100["cal100"] > 0 and slot_calories and slot_calories > 0:
            exact_g = (slot_calories / p100["cal100"]) * 100
            max_g   = self._get_cap(name)
            grams   = round(max(30, min(exact_g, max_g)) / 5) * 5

            f = grams / 100
            calories        = round(p100["cal100"]   * f, 1)
            protein_g       = round(p100["prot100"]  * f, 1)
            carbohydrates_g = round(p100["carb100"]  * f, 1)
            fats_g          = round(p100["fat100"]   * f, 1)
            fiber_g         = round(p100["fiber100"] * f, 1)
            sugars_g        = round(p100["sugar100"] * f, 1)
            sodium_mg       = round(p100["sodium100"]* f, 1)
        else:
            # Fallback: use stored averages, estimate grams from calorie_density
            grams    = round(float(item.get("calories", 0)) /
                             max(float(item.get("calorie_density", 100)), 1) * 100)
            grams    = round(max(30, min(grams, 600)) / 5) * 5
            calories        = round(float(item.get("calories",      0)), 1)
            protein_g       = round(float(item.get("protein",       0)), 1)
            carbohydrates_g = round(float(item.get("carbohydrates", 0)), 1)
            fats_g          = round(float(item.get("fats",          0)),  1)
            fiber_g         = round(float(item.get("fiber",         0)),  1)
            sugars_g        = round(float(item.get("sugars",        0)),  1)
            sodium_mg       = round(float(item.get("sodium",        0)),  1)

        return {
            "name":            name,
            "display_name":    name.replace("_", " ").title(),
            "serving_g":       grams,
            "serving_label":   self._serving_label(name, grams),
            "calories":        calories,
            "protein_g":       protein_g,
            "carbohydrates_g": carbohydrates_g,
            "fats_g":          fats_g,
            "fiber_g":         fiber_g,
            "sugars_g":        sugars_g,
            "sodium_mg":       sodium_mg,
        }