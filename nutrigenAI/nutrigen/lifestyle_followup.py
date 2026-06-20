

"""
NutriGen AI — Daily Follow-Up Engine
======================================
Takes what actually happened during the day and returns:
  - Notices explaining each issue
  - Recommended REAL meals from the user's food pool
    that fit their remaining calorie budget and match the advice
  - Tonight / Tomorrow tips
  - Day quality score

No generic food names — every suggestion comes from the actual nutrition.csv pool.
"""

from typing import List, Dict, Any, Optional
import pandas as pd


# ── Priority → how to score/sort the food pool ───────────────────────────────
PRIORITY_SORT = {
    "high_protein":  lambda df: df.sort_values("protein",        ascending=False),
    "high_carb":     lambda df: df.sort_values("carbohydrates",  ascending=False),
    "low_sugar":     lambda df: df.sort_values("sugars",         ascending=True),
    "low_sodium":    lambda df: df.sort_values("sodium",         ascending=True),
    "low_fat":       lambda df: df.sort_values("fats",           ascending=True),
    "magnesium":     lambda df: df.assign(
                         _s=df["protein"]*0.6 + df["fats"]*0.4
                     ).sort_values("_s", ascending=False),
    "water_rich":    lambda df: df.sort_values("calories",       ascending=True),
    "balanced":      lambda df: df.assign(
                         _s=abs(df["protein"]*4/df["calories"].replace(0,1)-0.30) +
                            abs(df["carbohydrates"]*4/df["calories"].replace(0,1)-0.40)
                     ).sort_values("_s"),
}


def _get_meal_recs(
    meals_df:      pd.DataFrame,
    remaining_cal: float,
    priority:      str,
    slot:          str,       # "dinner" | "snack" | "any"
    top_n:         int = 4,
    meal_gen=None,            # MealPlanGenerator instance for per-100g table
) -> List[Dict]:
    """
    Pull real meals from the food pool that fit the remaining calorie budget,
    then calculate EXACT grams (respecting the 200g cap) and serving labels.

    Each returned food has:
        name, display_name, serving_g, serving_label,
        calories, protein_g, carbohydrates_g, fats_g, fiber_g
    All values are recalculated from exact grams — not pool averages.
    """
    if meals_df is None or meals_df.empty or remaining_cal <= 0:
        return []

    # Cap the budget per suggestion at 800 kcal (realistic single meal)
    budget = min(remaining_cal, 800)

    tol = 0.40   # wider window so more foods qualify
    lo  = max(50, budget * (1 - tol))
    hi  = budget * (1 + tol)

    # Slot filter
    if "meal_type" in meals_df.columns and slot != "any":
        pool = meals_df[meals_df["meal_type"].isin([slot, "any"])].copy()
    else:
        pool = meals_df.copy()

    # Calorie window — use cap_calories if available (more accurate)
    cal_col = "cap_calories" if "cap_calories" in pool.columns else "calories"
    in_window = pool[(pool[cal_col] >= lo) & (pool[cal_col] <= hi)].copy()

    # Fallback: anything under budget+150
    if in_window.empty:
        in_window = pool[pool[cal_col] <= budget + 150].copy()

    if in_window.empty:
        return []

    # Sort by priority
    sorter = PRIORITY_SORT.get(priority, PRIORITY_SORT["balanced"])
    try:
        sorted_df = sorter(in_window)
    except Exception:
        sorted_df = in_window

    results = []
    for _, row in sorted_df.head(top_n).iterrows():
        name = row.get("name", "")
        r: Dict[str, Any] = {"name": name,
                              "display_name": name.replace("_", " ").title()}

        # ── Calculate exact grams at 200g cap ────────────────────────────────
        if meal_gen is not None:
            p100 = meal_gen._per100.get(name)
            if p100 and p100["cal100"] > 0:
                cap_g      = meal_gen._get_cap(name)          # e.g. 200g, 90g, 150g
                cap_kcal   = p100["cal100"] * cap_g / 100     # kcal at hard cap
                food_tgt   = min(budget, cap_kcal)            # don't overshoot budget
                exact_g    = food_tgt / p100["cal100"] * 100
                grams      = round(max(30, min(exact_g, cap_g)) / 5) * 5

                f = grams / 100
                r["serving_g"]        = grams
                r["serving_label"]    = meal_gen._serving_label(name, grams)
                r["calories"]         = round(p100["cal100"]   * f, 1)
                r["protein_g"]        = round(p100["prot100"]  * f, 1)
                r["carbohydrates_g"]  = round(p100["carb100"]  * f, 1)
                r["fats_g"]           = round(p100["fat100"]   * f, 1)
                r["fiber_g"]          = round(p100["fiber100"] * f, 1)
                r["sugars_g"]         = round(p100["sugar100"] * f, 1)
                r["sodium_mg"]        = round(p100["sodium100"]* f, 1)
            else:
                # Fallback: use pool averages
                r["serving_g"]        = None
                r["serving_label"]    = "1 serving"
                r["calories"]         = round(float(row.get("calories", 0)), 1)
                r["protein_g"]        = round(float(row.get("protein", 0)), 1)
                r["carbohydrates_g"]  = round(float(row.get("carbohydrates", 0)), 1)
                r["fats_g"]           = round(float(row.get("fats", 0)), 1)
                r["fiber_g"]          = round(float(row.get("fiber", 0)), 1)
                r["sugars_g"]         = round(float(row.get("sugars", 0)), 1)
                r["sodium_mg"]        = round(float(row.get("sodium", 0)), 1)
        else:
            # No generator — use pool averages as fallback
            r["serving_g"]        = None
            r["serving_label"]    = "1 serving"
            r["calories"]         = round(float(row.get("calories", 0)), 1)
            r["protein_g"]        = round(float(row.get("protein", 0)), 1)
            r["carbohydrates_g"]  = round(float(row.get("carbohydrates", 0)), 1)
            r["fats_g"]           = round(float(row.get("fats", 0)), 1)
            r["fiber_g"]          = round(float(row.get("fiber", 0)), 1)

        results.append(r)

    return results


def analyze_day(
    sleep_hours:     float,
    water_liters:    float,
    stress_level:    int,
    physical_effort: int,
    craving:         str,
    daily_calories:  float          = 2000,
    calories_eaten:  float          = 0,
    meals_df:        Optional[pd.DataFrame] = None,
    meal_gen=None,   # MealPlanGenerator — for exact gram calculation
) -> Dict[str, Any]:
    """
    Analyse a user's day and return personalised notices with
    real meal recommendations from their food pool.

    Parameters
    ----------
    sleep_hours     : hours slept last night
    water_liters    : total water today
    stress_level    : 1–5
    physical_effort : 1–5
    craving         : "sugar" | "salt" | "none"
    daily_calories  : the user's total daily calorie target
    calories_eaten  : calories already consumed today
    meals_df        : the full meals DataFrame from MealPlanGenerator
                      (used to find real food recommendations)
    """

    notices        : List[Dict] = []
    tonight        : List[str]  = []
    tomorrow       : List[str]  = []
    calorie_adjust : int        = 0
    score_deductions            = 0

    craving = (craving or "none").lower().strip()

    # Remaining calorie budget
    remaining_cal = max(0, daily_calories - calories_eaten)
    # Split remaining: ~70% dinner, ~30% snack (rough heuristic)
    dinner_budget = round(remaining_cal * 0.70)
    snack_budget  = round(remaining_cal * 0.30)

    def recs(priority, slot="dinner", budget=None):
        """Shorthand to get meal recommendations with exact portions."""
        b = budget if budget is not None else (
            dinner_budget if slot == "dinner" else snack_budget
        )
        return _get_meal_recs(meals_df, b, priority, slot, meal_gen=meal_gen)

    # ── 1. SLEEP ──────────────────────────────────────────────────────────────
    if sleep_hours < 5:
        meal_recs = recs("high_protein", "dinner")
        snack_recs = recs("high_protein", "snack")
        notices.append({
            "icon":    "😴",
            "level":   "danger",
            "title":   "Very poor sleep",
            "body":    f"Only {sleep_hours}h. Ghrelin (hunger hormone) is elevated and "
                       "insulin sensitivity is impaired. Expect higher appetite tomorrow.",
            "action":  "Eat high-protein tonight to stabilise hunger and protect muscle.",
            "dinner_recs": meal_recs,
            "snack_recs":  snack_recs,
        })
        calorie_adjust += 150
        tonight.append("Eat a high-protein dinner — it reduces overnight hunger.")
        tomorrow.append("Start tomorrow with a protein-rich breakfast (eggs or labneh).")
        score_deductions += 25

    elif sleep_hours < 7:
        meal_recs = recs("high_protein", "dinner")
        notices.append({
            "icon":    "😐",
            "level":   "warning",
            "title":   "Below optimal sleep",
            "body":    f"{sleep_hours}h is below the 7–9h ideal. Mild hunger increase expected.",
            "action":  "Add a protein-rich dinner tonight.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust += 75
        tomorrow.append("Aim for 7–9h sleep tonight.")
        score_deductions += 10

    elif sleep_hours > 9:
        meal_recs = recs("low_fat", "dinner")
        notices.append({
            "icon":    "😪",
            "level":   "info",
            "title":   "Oversleeping",
            "body":    f"{sleep_hours}h may signal low activity or fatigue. Calorie needs are slightly lower.",
            "action":  "Keep dinner light tonight.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust -= 50
        score_deductions += 5
    else:
        tonight.append(f"✅ Good sleep ({sleep_hours}h) — recovery is on track.")

    # ── 2. WATER ──────────────────────────────────────────────────────────────
    water_deficit = round(max(0, 2.5 - water_liters), 1)

    if water_liters < 1.0:
        snack_recs = recs("water_rich", "snack", snack_budget)
        notices.append({
            "icon":    "💧",
            "level":   "danger",
            "title":   "Severe dehydration risk",
            "body":    f"Only {water_liters}L today. Severe dehydration slows metabolism "
                       "and is often mistaken for hunger.",
            "action":  f"Drink {water_deficit}L more water tonight. Choose hydrating foods.",
            "dinner_recs": [],
            "snack_recs":  snack_recs,
        })
        tonight.append(f"Drink at least 2 glasses of water before bed.")
        tomorrow.append(f"Start tomorrow with 2 glasses of water before breakfast.")
        score_deductions += 20

    elif water_liters < 1.5:
        snack_recs = recs("water_rich", "snack", snack_budget)
        notices.append({
            "icon":    "💧",
            "level":   "warning",
            "title":   "Low water intake",
            "body":    f"{water_liters}L is below the 1.5L minimum. "
                       "Even mild dehydration reduces energy and focus.",
            "action":  f"Drink {water_deficit}L more — these foods also help hydration.",
            "dinner_recs": [],
            "snack_recs":  snack_recs,
        })
        tomorrow.append(f"Target 2.5L water tomorrow ({water_deficit}L more than today).")
        score_deductions += 12

    elif water_liters > 3.5:
        snack_recs = recs("low_sodium", "snack", snack_budget)
        notices.append({
            "icon":    "⚡",
            "level":   "info",
            "title":   "Very high water intake",
            "body":    f"Great hydration ({water_liters}L)! Make sure you're getting enough electrolytes.",
            "action":  "Include electrolyte-rich foods to maintain mineral balance.",
            "dinner_recs": [],
            "snack_recs":  snack_recs,
        })
    else:
        tonight.append(f"✅ Good hydration ({water_liters}L).")

    # ── 3. STRESS ─────────────────────────────────────────────────────────────
    if stress_level >= 4:
        meal_recs  = recs("magnesium", "dinner")
        snack_recs = recs("magnesium", "snack", snack_budget)
        notices.append({
            "icon":    "🧠",
            "level":   "warning",
            "title":   "High stress day",
            "body":    f"Stress {stress_level}/5 — elevated cortisol breaks down muscle "
                       "and spikes sugar cravings. Prioritise calming, anti-inflammatory foods.",
            "action":  "Eat magnesium and omega-3 rich foods tonight to lower cortisol.",
            "dinner_recs": meal_recs,
            "snack_recs":  snack_recs,
        })
        calorie_adjust += 100
        tonight.append("Eat a protein-rich, moderate-carb dinner to stabilise cortisol.")
        tomorrow.append("If stress continues, increase protein by 10% in tomorrow's plan.")
        score_deductions += 15

    elif stress_level == 3:
        meal_recs = recs("high_carb", "dinner")
        notices.append({
            "icon":    "😤",
            "level":   "info",
            "title":   "Moderate stress",
            "body":    "Mild cortisol elevation. Complex carbs boost serotonin naturally.",
            "action":  "Add a complex-carb dinner to help your mood tonight.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust += 50
        score_deductions += 5
    else:
        tonight.append(f"✅ Low stress ({stress_level}/5) — hormones are balanced.")

    # ── 4. PHYSICAL EFFORT ────────────────────────────────────────────────────
    if physical_effort >= 5:
        meal_recs = recs("high_carb", "dinner")
        notices.append({
            "icon":    "🔥",
            "level":   "success",
            "title":   "Maximum effort day",
            "body":    "Effort 5/5 — glycogen stores are significantly depleted. "
                       "You need carbohydrates urgently for recovery.",
            "action":  "Eat a high-carb dinner now — your muscles need glycogen.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust += 350
        tonight.append("Have a high-carb dinner — you earned it and your body needs it.")
        tomorrow.append(f"Add ~350 kcal to tomorrow's plan to cover today's burn.")

    elif physical_effort == 4:
        meal_recs = recs("high_carb", "dinner")
        notices.append({
            "icon":    "💪",
            "level":   "success",
            "title":   "High physical effort",
            "body":    f"Effort {physical_effort}/5 — good session. Replenish glycogen with carbs.",
            "action":  "Have a moderate-carb dinner to recover.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust += 200
        tonight.append("A carb-rich dinner will restore your energy for tomorrow.")

    elif physical_effort <= 1:
        meal_recs = recs("low_fat", "dinner")
        notices.append({
            "icon":    "🪑",
            "level":   "info",
            "title":   "Very low activity today",
            "body":    "Sedentary day — your body needs fewer calories tonight.",
            "action":  "Keep dinner light — lean protein and vegetables.",
            "dinner_recs": meal_recs,
            "snack_recs":  [],
        })
        calorie_adjust -= 100
        tonight.append("Keep dinner light — your body didn't burn much today.")
    else:
        tonight.append(f"✅ Moderate effort ({physical_effort}/5) — standard plan is fine.")

    # ── 5. CRAVINGS ───────────────────────────────────────────────────────────
    if craving == "sugar":
        snack_recs = recs("low_sugar", "snack", snack_budget)
        notices.append({
            "icon":    "🍬",
            "level":   "warning",
            "title":   "Sugar cravings",
            "body":    "Sugar cravings signal low blood glucose or fatigue. "
                       "Sweets cause a spike-crash cycle — complex carbs are better.",
            "action":  "Choose these lower-sugar options to satisfy the craving healthily.",
            "dinner_recs": [],
            "snack_recs":  snack_recs,
        })
        tonight.append("Craving sweets? Pick a low-sugar snack from the list above.")
        tomorrow.append("Increase complex carbs tomorrow to prevent recurring sugar cravings.")
        score_deductions += 5

    elif craving == "salt":
        snack_recs = recs("low_sodium", "snack", snack_budget)
        notices.append({
            "icon":    "🧂",
            "level":   "info",
            "title":   "Salt cravings",
            "body":    "Salt cravings often mean dehydration or low electrolytes.",
            "action":  "Have a small electrolyte-balanced snack and drink water.",
            "dinner_recs": [],
            "snack_recs":  snack_recs,
        })
        tonight.append("Salt craving? Have a small portion of one of the snacks listed.")

    # ── CALORIE ADHERENCE ─────────────────────────────────────────────────────
    DINNER_CAL_CAP = 800    # never suggest more than this for one dinner
    SAFE_PERCENT   = 0.40   # never suggest more than 40% of daily target for dinner
    dinner_ceiling = min(DINNER_CAL_CAP, daily_calories * SAFE_PERCENT)

    if daily_calories > 0 and calories_eaten >= 0:
        eaten_pct = calories_eaten / daily_calories * 100
        gap       = daily_calories - calories_eaten

        if gap > 1500:
            # Far behind — do NOT suggest eating it all; recommend balanced dinner
            notices.append({
                "icon":    "⚠️",
                "level":   "warning",
                "title":   "Very large calorie gap",
                "body":    (f"You've consumed {round(calories_eaten)} kcal of your "
                            f"{round(daily_calories)} kcal target — a {round(gap)} kcal deficit. "
                            "Eating this all at once would be unhealthy and unrealistic."),
                "action":  (f"Eat a balanced dinner (~{round(dinner_ceiling)} kcal) "
                            "and resume your full plan tomorrow."),
                "dinner_recs": recs("balanced", "dinner", dinner_ceiling),
                "snack_recs":  recs("balanced", "snack",  round(dinner_ceiling * 0.30)),
            })
            score_deductions += 20
            tonight.append(f"Eat a balanced dinner of ~{round(dinner_ceiling)} kcal — don't try to make up the full deficit tonight.")
            tomorrow.append("Resume your full plan tomorrow and eat every 3–4 hours to avoid large gaps.")

        elif gap > 500 and eaten_pct < 50:
            # Moderate shortfall — suggest catching up safely
            safe_dinner = min(dinner_ceiling, round(gap * 0.70))
            safe_snack  = min(300, round(gap * 0.30))
            notices.append({
                "icon":    "📊",
                "level":   "warning",
                "title":   "Calorie shortfall",
                "body":    (f"You've consumed {round(calories_eaten)} kcal of your "
                            f"{round(daily_calories)} kcal target ({round(eaten_pct)}%). "
                            f"You still have {round(gap)} kcal remaining."),
                "action":  f"Have a dinner of ~{safe_dinner} kcal and a snack of ~{safe_snack} kcal tonight.",
                "dinner_recs": recs("balanced", "dinner", safe_dinner),
                "snack_recs":  recs("balanced", "snack",  safe_snack),
            })
            score_deductions += 10
            tomorrow.append("Spread calories more evenly tomorrow — aim to eat every 3–4 hours.")

        elif eaten_pct > 110:
            notices.append({
                "icon":    "📊",
                "level":   "info",
                "title":   "Over daily target",
                "body":    (f"You've consumed {round(calories_eaten)} kcal — "
                            f"{round(eaten_pct - 100)}% over your {round(daily_calories)} kcal target."),
                "action":  "Keep dinner very light — salad or lean protein only.",
                "dinner_recs": recs("low_fat", "dinner", min(300, dinner_ceiling // 2)),
                "snack_recs":  [],
            })
            score_deductions += 5
            tonight.append("Keep dinner light — you've already hit your calorie target.")

    # ── SCORE ─────────────────────────────────────────────────────────────────
    score = max(0, 100 - score_deductions)
    if   score >= 85: score_label = "Excellent day 🌟"
    elif score >= 65: score_label = "Good day 👍"
    elif score >= 45: score_label = "Fair day 😐"
    else:             score_label = "Tough day 💪 — recovery needed"

    cal_gap = round(daily_calories - calories_eaten) if daily_calories > 0 else 0
    issue_count = sum([
        sleep_hours < 7,
        water_liters < 1.5,
        stress_level >= 4,
        craving != "none",
        cal_gap > 500,
    ])
    if issue_count == 0:
        summary = "Great day — your plan stays the same tomorrow."
    elif cal_gap > 1500:
        summary = (f"You're {cal_gap} kcal behind — have a balanced "
                   f"dinner (~{round(dinner_ceiling)} kcal) and resume fully tomorrow.")
    elif cal_gap > 500 and issue_count == 1:
        summary = f"You still have {cal_gap} kcal to go — plan a good dinner and snack."
    elif issue_count == 1:
        summary = "One thing to adjust tonight — see the notice below."
    else:
        summary = f"{issue_count} things need attention tonight."

    return {
        "score":          score,
        "score_label":    score_label,
        "summary":        summary,
        "notices":        notices,
        "tonight":        [t for t in tonight if not t.startswith("✅")] or
                          ["You're on track — no major adjustments needed tonight."],
        "tonight_good":   [t for t in tonight if t.startswith("✅")],
        "tomorrow":       tomorrow,
        "calorie_adjust": calorie_adjust,
        "remaining_cal":  round(remaining_cal),
        "inputs": {
            "sleep_hours":     sleep_hours,
            "water_liters":    water_liters,
            "stress_level":    stress_level,
            "physical_effort": physical_effort,
            "craving":         craving,
            "daily_calories":  daily_calories,
            "calories_eaten":  calories_eaten,
        },
    }