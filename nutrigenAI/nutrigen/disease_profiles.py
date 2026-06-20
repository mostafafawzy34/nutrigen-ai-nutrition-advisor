

"""
NutriGen AI — Disease Profiles
================================
Threshold keys: max_<col> / min_<col>
calorie_adjust: TDEE multiplier (1.0 = no change)
prefer_foods: specific food names that are boosted to top of selection for this disease
controlled_nutrients: shown per-meal in UI with color-coded safety indicator
"""

from typing import Dict, Any, List

DISEASES: Dict[str, Dict[str, Any]] = {

    "diabetes": {
        "display_name": "Type-2 Diabetes",
        "description":  "Low-sugar, controlled-carb meals to keep blood glucose stable.",
        "icon": "🩸", "color": "#ff9f43",
        "calorie_adjust": 1.0,
        "macro_targets": {"protein": 0.30, "carbs": 0.35, "fat": 0.35},
        "thresholds": {"max_sugars": 15.0, "max_carbohydrates": 45.0},
        "prefer_nutrient": "protein",
        "prefer_direction": "desc",
        "prefer_foods": [
            "grilled_chicken_breast","baked_salmon","boiled_eggs","scrambled_eggs",
            "grilled_fish","grilled_turkey","poached_chicken","baked_cod",
            "lentil_soup","salata_baladi","greek_yogurt","egg_white_omelette",
            "steamed_broccoli","mixed_vegetables","cucumber_slices","edamame_salted",
        ],
        "controlled_nutrients": {
            "sugars_g":        {"label": "Sugar", "limit": 15.0, "unit": "g",  "icon": "🍬"},
            "carbohydrates_g": {"label": "Carbs", "limit": 45.0, "unit": "g",  "icon": "🌾"},
        },
        "warnings": [
            "Each meal is capped at 15 g sugar and 45 g carbohydrates.",
            "High-protein foods are prioritised to slow glucose absorption.",
            "Monitor blood glucose after each meal — individual responses vary.",
            "Consult your endocrinologist before significant dietary changes.",
        ],
    },

    "hypertension": {
        "display_name": "High Blood Pressure",
        "description":  "Low-sodium DASH-style meals to reduce blood pressure.",
        "icon": "💓", "color": "#ee5a24",
        "calorie_adjust": 1.0,
        "macro_targets": None,
        "thresholds": {"max_sodium": 500.0, "max_fats": 25.0},
        "prefer_nutrient": "sodium",
        "prefer_direction": "asc",
        "prefer_foods": [
            "grilled_chicken_breast","baked_salmon","grilled_fish","baked_cod",
            "salata_baladi","steamed_broccoli","mixed_vegetables","brown_rice",
            "lentil_soup","cucumber_slices","apple","banana","oatmeal",
            "greek_yogurt","boiled_eggs","grilled_turkey",
        ],
        "controlled_nutrients": {
            "sodium_mg": {"label": "Sodium", "limit": 500.0, "unit": "mg", "icon": "🧂"},
        },
        "warnings": [
            "Each meal is capped at 500 mg sodium — targeting ≤ 1,500 mg/day total.",
            "Lowest-sodium foods are selected first for every meal.",
            "Avoid adding salt — use lemon juice and herbs instead.",
            "Monitor blood pressure regularly and follow your doctor's plan.",
        ],
    },

    "heart_disease": {
        "display_name": "Heart Disease",
        "description":  "Limits saturated fat and sodium; prioritises omega-3 rich fish.",
        "icon": "❤️", "color": "#c0392b",
        "calorie_adjust": 1.0,
        "macro_targets": {"protein": 0.25, "carbs": 0.45, "fat": 0.30},
        "thresholds": {"max_fats": 22.0, "max_sodium": 600.0},
        "prefer_nutrient": "fats",
        "prefer_direction": "asc",
        "prefer_foods": [
            "baked_salmon","grilled_salmon","tuna_steak","tuna_salad",
            "baked_cod","grilled_fish","grilled_sea_bass","baked_tilapia",
            "grilled_shrimp","lemon_garlic_shrimp","grilled_turkey",
            "grilled_chicken_breast","steamed_broccoli","mixed_vegetables",
            "brown_rice","oatmeal","salata_baladi","lentil_soup",
        ],
        "controlled_nutrients": {
            "fats_g":    {"label": "Fat",    "limit": 22.0,  "unit": "g",  "icon": "🥑"},
            "sodium_mg": {"label": "Sodium", "limit": 600.0, "unit": "mg", "icon": "🧂"},
        },
        "warnings": [
            "Each meal is capped at 22 g fat and 600 mg sodium.",
            "Omega-3 rich fish (salmon, tuna, cod, sea bass) are prioritised at dinner.",
            "Omega-3 fatty acids reduce inflammation and LDL cholesterol.",
            "Follow your cardiologist's specific dietary instructions.",
        ],
    },

    "kidney_disease": {
        "display_name": "Kidney Disease (CKD)",
        "description":  "Restricts protein and sodium to reduce kidney workload.",
        "icon": "🫘", "color": "#8e44ad",
        "calorie_adjust": 1.0,
        "macro_targets": {"protein": 0.15, "carbs": 0.55, "fat": 0.30},
        "thresholds": {"max_protein": 22.0, "max_sodium": 500.0},
        "prefer_nutrient": "protein",
        "prefer_direction": "asc",
        "prefer_foods": [
            "white_rice","brown_rice","baked_potato","mashed_potatoes",
            "pasta_with_tomato","apple","banana","mixed_fruit_bowl",
            "cucumber_slices","salata_baladi","steamed_broccoli",
            "mixed_vegetables","oatmeal","rice_pudding","lemon_tart",
        ],
        "controlled_nutrients": {
            "protein_g": {"label": "Protein", "limit": 22.0,  "unit": "g",  "icon": "🥩"},
            "sodium_mg": {"label": "Sodium",  "limit": 500.0, "unit": "mg", "icon": "🧂"},
        },
        "warnings": [
            "Each meal is capped at 22 g protein and 500 mg sodium.",
            "Low-protein foods are prioritised to minimise kidney workload.",
            "Avoid excess potassium: bananas, potatoes, tomatoes in large amounts.",
            "CKD diets must be personalised by a registered renal dietitian.",
        ],
    },

    "high_cholesterol": {
        "display_name": "High Cholesterol",
        "description":  "Limits total fat and sugars to reduce LDL and triglycerides.",
        "icon": "🫀", "color": "#fd79a8",
        "calorie_adjust": 1.0,
        "macro_targets": {"protein": 0.25, "carbs": 0.45, "fat": 0.30},
        "thresholds": {"max_fats": 20.0, "max_sugars": 20.0},
        "prefer_nutrient": "fats",
        "prefer_direction": "asc",
        "prefer_foods": [
            "oatmeal","baked_salmon","grilled_fish","tuna_salad","baked_cod",
            "lentil_soup","brown_rice","steamed_broccoli","mixed_vegetables",
            "apple","banana","grilled_chicken_breast","grilled_turkey",
            "greek_yogurt","salata_baladi","cucumber_slices",
        ],
        "controlled_nutrients": {
            "fats_g":   {"label": "Fat",   "limit": 20.0, "unit": "g", "icon": "🥑"},
            "sugars_g": {"label": "Sugar", "limit": 20.0, "unit": "g", "icon": "🍬"},
        },
        "warnings": [
            "Each meal is capped at 20 g fat and 20 g sugar.",
            "Oily fish and high-fibre foods actively lower LDL cholesterol.",
            "Soluble fibre (oats, legumes, apples) binds cholesterol in the gut.",
            "Statins work best alongside a low-saturated-fat diet.",
        ],
    },

    "obesity": {
        "display_name": "Obesity / Metabolic Syndrome",
        "description":  "Calorie-reduced, low-fat, low-sugar meals for weight management.",
        "icon": "⚖️", "color": "#00b894",
        "calorie_adjust": 0.85,
        "macro_targets": {"protein": 0.35, "carbs": 0.35, "fat": 0.30},
        "thresholds": {"max_calories": 550.0, "max_fats": 22.0, "max_sugars": 15.0},
        "prefer_nutrient": "protein",
        "prefer_direction": "desc",
        "prefer_foods": [
            "grilled_chicken_breast","grilled_turkey","baked_cod","grilled_fish",
            "egg_white_omelette","boiled_eggs","greek_yogurt","cucumber_slices",
            "salata_baladi","steamed_broccoli","mixed_vegetables","lentil_soup",
            "edamame_salted","apple","orange","watermelon",
        ],
        "controlled_nutrients": {
            "calories":  {"label": "Calories", "limit": 550.0, "unit": "kcal", "icon": "🔥"},
            "fats_g":    {"label": "Fat",      "limit": 22.0,  "unit": "g",    "icon": "🥑"},
            "sugars_g":  {"label": "Sugar",    "limit": 15.0,  "unit": "g",    "icon": "🍬"},
        },
        "warnings": [
            "A 15% calorie reduction is applied to your daily target automatically.",
            "Each meal is capped at 550 kcal, 22 g fat, and 15 g sugar.",
            "High-protein foods are prioritised to maximise satiety.",
            "Aim for at least 150 minutes of moderate activity per week.",
        ],
    },

    "gerd": {
        "display_name": "Acid Reflux / GERD",
        "description":  "Low-fat meals to reduce stomach acid and reflux symptoms.",
        "icon": "🔥", "color": "#e67e22",
        "calorie_adjust": 1.0,
        "macro_targets": None,
        "thresholds": {"max_fats": 18.0},
        "prefer_nutrient": "fats",
        "prefer_direction": "asc",
        "prefer_foods": [
            "oatmeal","brown_rice","white_rice","baked_potato","boiled_eggs",
            "grilled_chicken_breast","grilled_turkey","baked_cod","grilled_fish",
            "banana","apple","salata_baladi","steamed_broccoli","mixed_vegetables",
            "lentil_soup","greek_yogurt","cucumber_slices",
        ],
        "controlled_nutrients": {
            "fats_g": {"label": "Fat", "limit": 18.0, "unit": "g", "icon": "🥑"},
        },
        "warnings": [
            "Each meal is capped at 18 g fat — high fat is the primary GERD trigger.",
            "Eat smaller portions and avoid lying down for 2–3 hours after meals.",
            "Other triggers not tracked here: citrus, tomato, coffee, chocolate, alcohol.",
        ],
    },

    "ibs": {
        "display_name": "IBS (Irritable Bowel Syndrome)",
        "description":  "Low-fibre, low-FODMAP approach to reduce bloating and discomfort.",
        "icon": "🦠", "color": "#6c5ce7",
        "calorie_adjust": 1.0,
        "macro_targets": None,
        "thresholds": {"max_fiber": 5.0},
        "prefer_nutrient": "fiber",
        "prefer_direction": "asc",
        "prefer_foods": [
            "white_rice","boiled_eggs","grilled_chicken_breast","grilled_turkey",
            "baked_potato","mashed_potatoes","banana","grilled_fish","baked_cod",
            "scrambled_eggs","oatmeal","cucumber_slices","salata_baladi",
        ],
        "controlled_nutrients": {
            "fiber_g": {"label": "Fiber", "limit": 5.0, "unit": "g", "icon": "🌿"},
        },
        "warnings": [
            "Each meal is capped at 5 g fibre to reduce gut fermentation.",
            "Low-fibre foods are selected first to minimise IBS triggers.",
            "IBS triggers vary — keep a food diary and note reactions.",
            "A dietitian can guide a full low-FODMAP elimination trial.",
        ],
    },

    "gout": {
        "display_name": "Gout / High Uric Acid",
        "description":  "Limits high-purine foods (red meat, organ meats, shellfish).",
        "icon": "🦴", "color": "#74b9ff",
        "calorie_adjust": 1.0,
        "macro_targets": None,
        "thresholds": {"max_protein": 28.0},
        "prefer_nutrient": "protein",
        "prefer_direction": "asc",
        "prefer_foods": [
            "white_rice","brown_rice","baked_potato","mashed_potatoes","oatmeal",
            "apple","banana","mixed_fruit_bowl","cucumber_slices","salata_baladi",
            "steamed_broccoli","mixed_vegetables","pasta_with_tomato","lentil_soup",
        ],
        "controlled_nutrients": {
            "protein_g": {"label": "Protein", "limit": 28.0, "unit": "g", "icon": "🥩"},
        },
        "warnings": [
            "Each meal is capped at 28 g protein — a proxy for purine load.",
            "Low-purine plant foods and carbohydrates are prioritised.",
            "Drink 2–3 L of water daily to flush uric acid.",
            "Alcohol (especially beer) and fructose drinks raise uric acid — avoid.",
        ],
    },

    "celiac": {
        "display_name": "Celiac / Gluten-Free",
        "description":  "Excludes known gluten-containing dishes from your plan.",
        "icon": "🌾", "color": "#f9ca24",
        "calorie_adjust": 1.0,
        "macro_targets": None,
        "thresholds": {},
        "prefer_nutrient": None,
        "prefer_direction": "asc",
        "prefer_foods": [
            "white_rice","brown_rice","baked_potato","grilled_chicken_breast",
            "baked_salmon","boiled_eggs","grilled_fish","salata_baladi",
            "steamed_broccoli","mixed_vegetables","apple","banana","oatmeal",
        ],
        "controlled_nutrients": {},
        "warnings": [
            "All known gluten-containing dishes are excluded.",
            "Cross-contamination can occur in shared kitchens — always inform staff.",
            "Hidden gluten sources: soy sauce, malt vinegar, some processed foods.",
            "A gluten_free column in the CSV would improve accuracy further.",
        ],
    },
}


def merge_profiles(disease_ids: List[str]) -> Dict[str, Any]:
    """
    Merge multiple disease profiles into one combined constraint set.

    Merging rules
    -------------
    thresholds   : strictest value wins
                     max_* → take the minimum across profiles
                     min_* → take the maximum across profiles
    calorie_adjust : multiply all together (compound deficit/surplus)
    macro_targets  : first non-None profile's targets
    warnings       : concatenate all
    prefer_nutrient: first non-None profile's preference
    gluten_free    : True if ANY profile is celiac
    """
    if not disease_ids:
        return {}

    profiles = [get_profile(d) for d in disease_ids]

    # Thresholds — strictest wins
    merged_thresh: Dict[str, float] = {}
    for p in profiles:
        for key, val in p["thresholds"].items():
            if key not in merged_thresh:
                merged_thresh[key] = val
            elif key.startswith("min_"):
                merged_thresh[key] = max(merged_thresh[key], val)
            else:
                merged_thresh[key] = min(merged_thresh[key], val)

    # Calorie adjust — product
    cal_adj = 1.0
    for p in profiles:
        cal_adj *= p["calorie_adjust"]

    # Macro targets — first non-None
    macro_targets = None
    for p in profiles:
        if p.get("macro_targets") is not None:
            macro_targets = p["macro_targets"]
            break

    # Prefer nutrient — first non-None
    prefer_nutrient = None
    prefer_direction = "asc"
    for p in profiles:
        if p.get("prefer_nutrient") is not None:
            prefer_nutrient = p["prefer_nutrient"]
            prefer_direction = p.get("prefer_direction", "asc")
            break

    # Prefer foods — union of all disease prefer_foods
    prefer_foods: List[str] = []
    seen_pf: set = set()
    for p in profiles:
        for f in p.get("prefer_foods", []):
            if f not in seen_pf:
                prefer_foods.append(f)
                seen_pf.add(f)

    # Controlled nutrients — merge all profiles
    controlled_nutrients: Dict = {}
    for p in profiles:
        controlled_nutrients.update(p.get("controlled_nutrients", {}))

    # Celiac check
    gluten_free = "celiac" in disease_ids

    # Warnings — all combined
    warnings: List[str] = []
    for p in profiles:
        warnings.extend(p.get("warnings", []))

    return {
        "disease_ids":          disease_ids,
        "display_names":        [p["display_name"] for p in profiles],
        "thresholds":           merged_thresh,
        "calorie_adjust":       round(cal_adj, 4),
        "macro_targets":        macro_targets,
        "prefer_nutrient":      prefer_nutrient,
        "prefer_direction":     prefer_direction,
        "prefer_foods":         prefer_foods,
        "controlled_nutrients": controlled_nutrients,
        "gluten_free":          gluten_free,
        "warnings":             warnings,
    }

def get_profile(disease_id: str) -> Dict[str, Any]:
    """Return a single disease profile dict. Raises KeyError if not found."""
    if disease_id not in DISEASES:
        raise KeyError(f"Unknown disease: '{disease_id}'. "
                       f"Valid options: {list(DISEASES.keys())}")
    return DISEASES[disease_id]


def get_all_diseases() -> List[Dict[str, Any]]:
    """Return all disease profiles for UI dropdown, sorted alphabetically."""
    return sorted(
        [{"id": k, **v} for k, v in DISEASES.items()],
        key=lambda x: x["display_name"],
    )


# ── Gluten-containing meal names ──────────────────────────────────────────────
# Used by celiac filter — any meal whose name contains these keywords
# or is in this list is excluded.
GLUTEN_MEALS: List[str] = [
    "spaghetti_bolognese", "spaghetti_carbonara", "lasagna", "ravioli",
    "gnocchi", "pasta_salad", "pasta_with_tomato", "pasta_bechamel",
    "macarona_bashamel", "Macaroni and Cheese", "bread_pudding",
    "french_toast", "pancakes", "waffles", "donuts", "beignets",
    "churros", "croissant", "bruschetta", "garlic_bread",
    "club_sandwich", "hamburger", "hot_dog", "pulled_pork_sandwich",
    "chicken_sandwich", "chicken_quesadilla", "breakfast_burrito",
    "breakfast_quesadilla", "croque_madame", "cream_cheese_bagel",
    "smoked_salmon_bagel", "avocado_toast", "whole_wheat_toast",
    "white_toast", "peanut_butter_toast", "ricotta_toast",
    "feteer_meshaltet", "feteer_eshta", "kaak",
    "hawawshi", "grilled_kofta_sandwich", "liver_sandwich",
    "ful_sandwich", "chicken_hawawshi", "taameya",
    "basbousa", "konafa", "qatayef", "umm_ali", "baklava",
    "baklava_egyptian", "chocolate_brownie", "fruit_tart",
    "apple_crumble", "lemon_tart", "shawarma",
    "veggie_wrap", "chicken_caesar_wrap", "greek_wrap",
    "egg_salad_sandwich", "turkey_sandwich", "ful_sandwich_snack",
    "crackers_with_cheese", "salted_crackers", "whole_grain_crackers",
    "toast_with_jam", "granola", "granola_with_milk", "cereal_with_milk",
    "ramen", "pad_thai", "pho",
]