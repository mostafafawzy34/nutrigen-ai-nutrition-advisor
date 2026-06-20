"""
NutriGen — Dataset Fixer
========================
Applies 4 fixes to nutrition.csv:

  Fix 1 — Correct serving sizes for 7 foods with unrealistic ranges
  Fix 2 — Add health_score column (1.0–5.0) to every food
  Fix 3 — Move/fix meal_type for clearly misplaced foods
  Fix 4 — Recalculate calorie_density from corrected serving sizes

Run:
    python fix_dataset.py
Output:
    nutrition.csv          (fixed version, same folder as script)
    processed_meals.csv    (same content)
"""

import pandas as pd
import numpy as np
import os

# ── SERVING SIZE CORRECTIONS ──────────────────────────────────────────────────
# Format: label → [new serving sizes in grams]
# Rule: breakfast items 80-200g, snacks 30-150g, mains 150-300g
SERVING_FIXES = {
    # Was 250-500g — unrealistic for a bowl breakfast
    "smoothie_bowl":     [200, 250, 300, 350, 400],
    "acai_bowl":         [200, 250, 300, 350, 400],
    "protein_smoothie":  [200, 250, 300, 350, 400],
    # Was 250-500g — a full Turkish breakfast platter, reduce
    "turkish_breakfast": [200, 250, 300, 350, 400],
    # Soups as snacks — reduce to realistic cup/bowl sizes
    "miso_soup":         [150, 200, 250, 300, 350],
    "Hot and Sour Soup": [150, 200, 250, 300, 350],
    # Nachos snack — reduce to realistic portion
    "nachos":            [60,  80, 100, 130, 150],
}

# ── MEAL TYPE FIXES ───────────────────────────────────────────────────────────
# Foods that were in the wrong slot
MEAL_TYPE_FIXES = {
    # These are too indulgent to be a regular snack — move to dessert
    "om_ali":    "dessert",
    "konafa":    "dessert",
    "basbousa":  "dessert",
    "qatayef":   "dessert",
    "luqaimat":  "dessert",
    # Foie gras / escargots are dinner not lunch
    "foie_gras":   "dinner",
    "escargots":   "dinner",
    # Poutine / nachos are treat/any
    "poutine":  "any",
    "nachos":   "any",
}

# ── HEALTH SCORE FORMULA ──────────────────────────────────────────────────────
def compute_health_score(row) -> float:
    """
    Score each food 1.0–5.0 based on nutritional quality.

    Rules (applied per average serving):
      Start at 5.0
      Sodium  > 800mg  → -1.5
      Sodium  > 500mg  → -0.5
      Sugars  > 25g    → -1.0
      Sugars  > 15g    → -0.5
      Fats    > 35g    → -1.0
      Fats    > 22g    → -0.25
      Calories> 700    → -0.5
      Protein > 20g    → +0.5
      Fiber   > 3g     → +0.5
      Clamp to [1.0, 5.0]
    """
    score = 5.0
    if   row["sodium"]   > 800:  score -= 1.5
    elif row["sodium"]   > 500:  score -= 0.5
    if   row["sugars"]   > 25:   score -= 1.0
    elif row["sugars"]   > 15:   score -= 0.5
    if   row["fats"]     > 35:   score -= 1.0
    elif row["fats"]     > 22:   score -= 0.25
    if   row["calories"] > 700:  score -= 0.5
    if   row["protein"]  > 20:   score += 0.5
    if   row["fiber"]    > 3:    score += 0.5
    return round(max(1.0, min(5.0, score)), 1)


def make_rows_from_base(label, meal_type, new_weights, original_row_100g):
    """Rebuild rows for a food using new serving sizes and per-100g base values."""
    rows = []
    for w in new_weights:
        f = w / 100
        rows.append({
            "label":           label,
            "meal_type":       meal_type,
            "weight":          w,
            "calories":        round(original_row_100g["cal100"]   * f),
            "protein":         round(original_row_100g["prot100"]  * f, 1),
            "carbohydrates":   round(original_row_100g["carb100"]  * f, 1),
            "fats":            round(original_row_100g["fat100"]   * f, 1),
            "fiber":           round(original_row_100g["fiber100"] * f, 1),
            "sugars":          round(original_row_100g["sugar100"] * f, 1),
            "sodium":          round(original_row_100g["na100"]    * f),
            "calorie_density": round(original_row_100g["cal100"],  1),
            "carbs":           round(original_row_100g["carb100"]  * f, 1),
        })
    return rows


def main():
    print("=" * 60)
    print("NUTRIGEN — DATASET FIXER")
    print("=" * 60)

    script_dir = os.path.dirname(os.path.abspath(__file__))
    src = os.path.join(script_dir, "nutrition.csv")

    if not os.path.exists(src):
        print(f"❌ nutrition.csv not found in {script_dir}")
        return

    df = pd.read_csv(src)
    df.columns = df.columns.str.strip().str.lower()
    print(f"\n[1/5] Loaded: {df.label.nunique()} foods, {len(df)} rows")

    # ── Fix 1: Correct serving sizes ─────────────────────────────────────────
    print("\n[2/5] Fixing serving sizes for unrealistic foods...")
    fixed_labels = []

    for label, new_weights in SERVING_FIXES.items():
        existing = df[df.label == label]
        if existing.empty:
            print(f"  ⚠ '{label}' not found — skipping")
            continue

        # Calculate per-100g values from the smallest existing serving
        smallest = existing.sort_values("weight").iloc[0]
        w0 = smallest["weight"]
        base = {
            "cal100":   smallest["calories"]      / w0 * 100,
            "prot100":  smallest["protein"]       / w0 * 100,
            "carb100":  smallest["carbohydrates"] / w0 * 100,
            "fat100":   smallest["fats"]          / w0 * 100,
            "fiber100": smallest.get("fiber", 0)  / w0 * 100,
            "sugar100": smallest.get("sugars", 0) / w0 * 100,
            "na100":    smallest.get("sodium", 0) / w0 * 100,
        }

        meal_type = existing["meal_type"].iloc[0]
        new_rows = make_rows_from_base(label, meal_type, new_weights, base)

        # Remove old rows and add new ones
        df = df[df.label != label]
        df = pd.concat([df, pd.DataFrame(new_rows)], ignore_index=True)
        fixed_labels.append(label)
        old_range = f"{existing.weight.min()}-{existing.weight.max()}g"
        new_range = f"{new_weights[0]}-{new_weights[-1]}g"
        print(f"  ✅ {label}: {old_range} → {new_range}")

    # ── Fix 2: Meal type corrections ─────────────────────────────────────────
    print("\n[3/5] Fixing meal type assignments...")
    for label, new_type in MEAL_TYPE_FIXES.items():
        mask = df.label == label
        if mask.sum() == 0:
            print(f"  ⚠ '{label}' not found")
            continue
        old_type = df.loc[mask, "meal_type"].iloc[0]
        df.loc[mask, "meal_type"] = new_type
        print(f"  ✅ {label}: {old_type} → {new_type}")

    # ── Fix 3: Add health_score ───────────────────────────────────────────────
    print("\n[4/5] Computing health scores...")
    # Average per food to score
    num_cols = ["calories", "protein", "carbohydrates", "fats", "fiber", "sugars", "sodium"]
    for col in num_cols:
        df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0)

    avg = df.groupby("label")[num_cols].mean().reset_index()
    avg["health_score"] = avg.apply(compute_health_score, axis=1)
    score_map = avg.set_index("label")["health_score"].to_dict()
    df["health_score"] = df["label"].map(score_map)

    score_dist = df.groupby("label")["health_score"].first().value_counts().sort_index()
    print("  Score distribution (unique foods):")
    for score, count in score_dist.items():
        bar = "█" * int(count / 2)
        print(f"    {score}: {count:3d} foods  {bar}")

    # ── Fix 4: Rebuild derived columns ───────────────────────────────────────
    print("\n[5/5] Rebuilding derived columns...")
    df["calorie_density"] = (df["calories"] / (df["weight"] / 100)).round(1)
    df["carbs"] = df["carbohydrates"]

    # Rebuild label_encoded
    labels_sorted = sorted(df["label"].unique())
    df["label_encoded"] = df["label"].map(
        {lbl: i for i, lbl in enumerate(labels_sorted)}
    )

    # ── Save ──────────────────────────────────────────────────────────────────
    col_order = [
        "label", "meal_type", "weight", "calories", "protein", "carbohydrates",
        "fats", "fiber", "sugars", "sodium", "calorie_density", "carbs",
        "health_score", "label_encoded",
    ]
    col_order = [c for c in col_order if c in df.columns]
    df = df[col_order]

    out1 = os.path.join(script_dir, "nutrition.csv")
    out2 = os.path.join(script_dir, "processed_meals.csv")
    df.to_csv(out1, index=False)
    df.to_csv(out2, index=False)

    print(f"\n✅ Saved: {out1}")
    print(f"✅ Saved: {out2}")
    print(f"   Total: {df.label.nunique()} foods, {len(df)} rows")
    print(f"   New columns: meal_type, health_score")

    # ── Verify ────────────────────────────────────────────────────────────────
    print("\n--- Verify: sample health scores ---")
    sample = ["grilled_chicken_breast", "scrambled_eggs", "baby_back_ribs",
              "baked_salmon", "chocolate_cake", "salata_baladi", "hummus",
              "nachos", "smoothie_bowl", "foul_baladi"]
    check = df.groupby("label")[["health_score","calories","sodium","sugars"]].mean().round(1)
    for food in sample:
        if food in check.index:
            r = check.loc[food]
            print(f"  {food:<30} score={r.health_score}  cal={r.calories}  Na={r.sodium}mg  sugar={r.sugars}g")

    print("\n" + "=" * 60)
    print("DONE — replace nutrition.csv and processed_meals.csv")
    print("=" * 60)


if __name__ == "__main__":
    main()