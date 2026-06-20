"""
NutriGen AI — Flask API
========================
Run:  python app.py   (port 8000)

Endpoints
---------
GET  /                          Dashboard UI
POST /predict                   BMR / TDEE / macro targets
GET  /diseases/list             All supported diseases for UI dropdown
POST /meal-plan/generate        Full-day plan with optional disease filtering
POST /meals/swap                Swap one meal inside a plan (meal-based only)
GET  /meals/list                All meals with macros
POST /followup/analyze          End-of-day lifestyle follow-up analysis
GET  /recommend/stats           Legacy
POST /recommend/similar         Legacy
"""

from flask import Flask, request, jsonify, render_template_string
from flask_cors import CORS
import os
from dotenv import load_dotenv
import joblib
import pandas as pd
import json

from meal_plan_generator import MealPlanGenerator
from disease_profiles import get_all_diseases, merge_profiles, GLUTEN_MEALS
from lifestyle_followup import analyze_day

load_dotenv()

app = Flask(__name__)
CORS(app, origins=os.getenv("CORS_ORIGINS", "*").split(","), supports_credentials=True)

# ── paths ─────────────────────────────────────────────────────────────────────
MODEL_PATH          = "models/nutrition_model.pkl"
SCALER_PATH         = "models/scaler.pkl"
RECOMMENDATION_PATH = "models/meal_recommendation_system.pkl"
NUTRITION_CSV       = "processed_meals.csv"

# ── optional ML models ────────────────────────────────────────────────────────
try:
    _model  = joblib.load(MODEL_PATH)
    _scaler = joblib.load(SCALER_PATH)
    MODEL_LOADED = True
    print("✅ Nutrition ML Model loaded")
except Exception:
    MODEL_LOADED = False
    print("⚠️  ML Model not found — using formula")

try:
    recommendation_system = joblib.load(RECOMMENDATION_PATH)
    RECOMMENDATION_LOADED = True
    print("✅ Recommendation System loaded")
except Exception:
    RECOMMENDATION_LOADED = False
    recommendation_system = None

# ── nutrition CSV ─────────────────────────────────────────────────────────────
try:
    _raw_full = pd.read_csv(NUTRITION_CSV)
    _raw_full.columns = _raw_full.columns.str.strip().str.lower()

    # ── STRICT SLICE: only rows at index ≥ 492 ───────────────────────────────
    # Rows 0–491 remain in processed_meals.csv but are NEVER used here.
    _raw = _raw_full.iloc[492:].reset_index(drop=True).copy()

    # Meal_type lookup from post-492 slice only
    _meal_type_map = {}
    if "meal_type" in _raw.columns:
        _label_col = "label" if "label" in _raw.columns else "name"
        _meal_type_map = _raw.groupby(_label_col)["meal_type"].first().to_dict()

    # Only aggregate numeric columns
    _str_cols  = {"label", "name", "meal_type"}
    _num_cols  = [c for c in _raw.columns if c not in _str_cols]
    _agg       = {c: (c, "mean") for c in _num_cols}

    MEALS_SUMMARY = _raw.groupby("label").agg(**_agg).reset_index()
    MEALS_SUMMARY = MEALS_SUMMARY.rename(columns={"label": "name"})

    # Re-attach meal_type
    MEALS_SUMMARY["meal_type"] = (
        MEALS_SUMMARY["name"].map(_meal_type_map).fillna("any")
    )

    # Coerce numeric columns
    for col in MEALS_SUMMARY.columns:
        if col not in ("name", "meal_type"):
            MEALS_SUMMARY[col] = pd.to_numeric(
                MEALS_SUMMARY[col], errors="coerce"
            ).fillna(0).round(1)

    NUTRITION_LOADED = True
    print(f"✅ processed_meals.csv: {len(MEALS_SUMMARY)} meals (rows 492+ only)")
except Exception as exc:
    NUTRITION_LOADED = False
    MEALS_SUMMARY = pd.DataFrame()
    print(f"⚠️  processed_meals.csv failed: {exc}")

# ── meal plan generator ───────────────────────────────────────────────────────
try:
    MEAL_GEN = MealPlanGenerator(NUTRITION_CSV)
    MEAL_GEN_LOADED = True
    print("✅ Meal Plan Generator ready")
except Exception as exc:
    MEAL_GEN_LOADED = False
    MEAL_GEN = None
    print(f"⚠️  Meal Plan Generator failed: {exc}")

# ── constants ─────────────────────────────────────────────────────────────────
ACTIVITY_MULTIPLIERS = {
    "sedentary": 1.2, "light": 1.375, "moderate": 1.55,
    "active": 1.725, "very_active": 1.9,
}
GOAL_ADJUSTMENTS = {
    "lose_weight": -500, "maintain_weight": 0,
    "gain_weight": 500,  "build_muscle": 300,
}

# ═════════════════════════════════════════════════════════════════════════════
# Dashboard HTML
# ═════════════════════════════════════════════════════════════════════════════
HTML_DASHBOARD = r"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>NutriGen AI</title>
<link href="https://fonts.googleapis.com/css2?family=Syne:wght@400;700;800&family=DM+Sans:wght@300;400;500&display=swap" rel="stylesheet">
<style>
:root{--bg:#0d0f12;--sf:#161a20;--bd:#252b34;--ac:#b8ff57;--bl:#57d6ff;--tx:#e8edf3;--mt:#6b7585;--rd:#ff5757;--or:#ff9f43;--r:12px}
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:'DM Sans',sans-serif;background:var(--bg);color:var(--tx);padding:36px 20px}
.wrap{max-width:900px;margin:0 auto}
h1{font-family:'Syne',sans-serif;font-size:2.2rem;font-weight:800}
h1 span{color:var(--ac)}
.hero-sub{color:var(--mt);font-size:.9rem;margin-top:6px;margin-bottom:32px}
.card{background:var(--sf);border:1px solid var(--bd);border-radius:var(--r);padding:26px;margin-bottom:18px}
.ct{font-family:'Syne',sans-serif;font-size:.88rem;font-weight:700;text-transform:uppercase;letter-spacing:.05em;color:var(--ac);margin-bottom:16px;display:flex;align-items:center;gap:8px}
.badge{font-size:.65rem;padding:2px 8px;border-radius:20px;background:rgba(184,255,87,.12);border:1px solid rgba(184,255,87,.2);color:var(--ac)}
.badge.bl{background:rgba(87,214,255,.12);border-color:rgba(87,214,255,.2);color:var(--bl)}
.badge.or{background:rgba(255,159,67,.12);border-color:rgba(255,159,67,.2);color:var(--or)}
.g2{display:grid;grid-template-columns:1fr 1fr;gap:12px;margin-bottom:12px}
.g3{display:grid;grid-template-columns:1fr 1fr 1fr;gap:12px;margin-bottom:12px}
.fld{margin-bottom:12px}
label{display:block;font-size:.72rem;font-weight:500;color:var(--mt);margin-bottom:5px;text-transform:uppercase;letter-spacing:.04em}
input,select{width:100%;padding:10px 13px;background:var(--bg);border:1px solid var(--bd);border-radius:7px;color:var(--tx);font-family:'DM Sans',sans-serif;font-size:.88rem;outline:none;transition:border .15s}
input:focus,select:focus{border-color:var(--ac)}
select option{background:#1a1f27}
.btn{width:100%;padding:12px;border:none;border-radius:8px;font-family:'Syne',sans-serif;font-size:.88rem;font-weight:700;letter-spacing:.04em;cursor:pointer;margin-top:12px;transition:opacity .2s,transform .1s}
.btn:active{transform:scale(.99)}
.btn-g{background:var(--ac);color:#0d0f12}
.btn-b{background:var(--bl);color:#0d0f12}
.btn-o{background:transparent;border:1px solid var(--bd);color:var(--tx)}
.btn-o:hover{border-color:var(--ac);color:var(--ac)}
.btn:hover{opacity:.85}
/* output boxes */
.out{margin-top:14px;background:#0a0c0f;border:1px solid var(--bd);border-radius:8px;padding:14px;display:none;font-size:.83rem}
.out.on{display:block}
/* disease selector */
.dis-grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:8px;margin-top:8px}
.dis-chip{background:var(--bg);border:1.5px solid var(--bd);border-radius:8px;padding:10px 12px;cursor:pointer;transition:border .15s,background .15s;user-select:none}
.dis-chip:hover{border-color:var(--mt)}
.dis-chip.sel{border-color:var(--or);background:rgba(255,159,67,.07)}
.dis-chip .di{font-size:1.2rem;margin-bottom:4px}
.dis-chip .dn{font-family:'Syne',sans-serif;font-weight:700;font-size:.78rem;color:var(--tx)}
.dis-chip .dd{font-size:.7rem;color:var(--mt);margin-top:2px;line-height:1.4}
.sel-banner{display:none;background:rgba(255,159,67,.1);border:1px solid rgba(255,159,67,.25);border-radius:8px;padding:10px 14px;margin-top:10px;font-size:.8rem;color:var(--or)}
.sel-banner.on{display:block}
/* macro pills */
.mp{display:grid;gap:8px;margin-bottom:14px}
.mp.c4{grid-template-columns:repeat(4,1fr)}
.mp.c6{grid-template-columns:repeat(6,1fr)}
.pill{background:var(--bg);border:1px solid var(--bd);border-radius:8px;padding:10px 8px;text-align:center}
.pill .v{font-family:'Syne',sans-serif;font-size:1.15rem;font-weight:700;color:var(--ac)}
.pill .l{font-size:.68rem;color:var(--mt);margin-top:2px;text-transform:uppercase}
/* plan meals */
.pm{background:var(--bg);border:1px solid var(--bd);border-radius:10px;padding:14px;margin-bottom:10px}
.pm-hd{font-family:'Syne',sans-serif;font-weight:700;font-size:.88rem;display:flex;justify-content:space-between;align-items:center;margin-bottom:10px}
.pm-cal{color:var(--ac)}
.fr{display:flex;justify-content:space-between;align-items:flex-start;padding:8px 0;border-top:1px solid var(--bd)}
.fn{font-weight:500;font-size:.85rem;text-transform:capitalize}
.fm{font-size:.72rem;color:var(--mt);margin-top:2px}
.fc{font-size:.82rem;color:var(--bl);white-space:nowrap;margin-left:10px}
/* swap button inline */
.swap-btn{background:transparent;border:1px solid var(--bd);color:var(--mt);border-radius:6px;padding:3px 10px;font-size:.7rem;cursor:pointer;margin-left:8px;transition:border .15s,color .15s}
.swap-btn:hover{border-color:var(--ac);color:var(--ac)}
/* plan total block */
.ptot{background:rgba(184,255,87,.05);border:1px solid rgba(184,255,87,.15);border-radius:8px;padding:12px;margin-top:6px}
.ptot-hd{font-family:'Syne',sans-serif;font-size:.72rem;text-transform:uppercase;letter-spacing:.05em;color:var(--ac);margin-bottom:10px}
/* disease warning block */
.dwarn{background:rgba(255,159,67,.07);border:1px solid rgba(255,159,67,.2);border-radius:8px;padding:12px;margin-bottom:12px}
.dwarn-hd{font-family:'Syne',sans-serif;font-size:.72rem;text-transform:uppercase;color:var(--or);margin-bottom:8px;letter-spacing:.04em}
.dwarn ul{padding-left:16px}
.dwarn li{font-size:.78rem;color:var(--tx);margin-bottom:4px;line-height:1.5}
/* meta row */
.mr{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;font-size:.78rem}
.mr-i span{color:var(--mt);display:block;margin-bottom:2px}
.divider{border:none;border-top:1px solid var(--bd);margin:12px 0}
.tip{font-size:.75rem;color:var(--mt);margin-top:8px;line-height:1.5}
.ssub{font-size:.78rem;color:var(--mt);margin-bottom:14px}
.ld{color:var(--mt)}
.err{color:var(--rd)}
.btn-toggle{width:100%;padding:10px 14px;background:rgba(87,214,255,.06);border:1px solid rgba(87,214,255,.2);color:var(--bl);border-radius:8px;cursor:pointer;font-family:'DM Sans',sans-serif;font-size:.82rem;text-align:left;transition:background .15s}
.btn-toggle:hover{background:rgba(87,214,255,.12)}
.meas-sep{border:none;border-top:1px solid var(--bd);margin:18px 0}
.sec-lbl{font-family:'Syne',sans-serif;font-size:.78rem;font-weight:700;text-transform:uppercase;letter-spacing:.05em;color:var(--tx);margin-bottom:10px}
.sec-note{font-size:.65rem;color:var(--mt);font-family:'DM Sans',sans-serif;font-weight:400;text-transform:none;letter-spacing:0;margin-left:6px}
.meas-info{font-size:.75rem;color:var(--mt);line-height:1.6;margin-bottom:12px}
.meas-tip{font-size:.63rem;color:var(--mt);margin-top:3px;line-height:1.4}
/* scale buttons */
.scale-row{display:flex;gap:6px;margin-top:6px;margin-bottom:4px}
.scale-btn{flex:1;padding:8px 4px;background:var(--bg);border:1px solid var(--bd);border-radius:7px;color:var(--mt);cursor:pointer;font-size:.78rem;font-family:'Syne',sans-serif;font-weight:700;display:flex;flex-direction:column;align-items:center;gap:3px;transition:all .15s}
.scale-btn span{font-size:.58rem;font-family:'DM Sans',sans-serif;font-weight:400;text-align:center;line-height:1.2}
.scale-btn:hover{border-color:var(--ac);color:var(--ac)}
.scale-btn.active{background:rgba(184,255,87,.12);border-color:var(--ac);color:var(--ac)}
/* craving buttons */
.craving-row{display:flex;gap:8px;margin-top:6px}
.craving-btn{flex:1;padding:10px;background:var(--bg);border:1px solid var(--bd);border-radius:8px;color:var(--mt);cursor:pointer;font-size:.82rem;font-family:'Syne',sans-serif;font-weight:700;transition:all .15s}
.craving-btn:hover{border-color:var(--ac)}
.craving-btn.active{background:rgba(184,255,87,.12);border-color:var(--ac);color:var(--ac)}
/* followup result */
.btn-or{background:#ff9f43;color:#0d0f12}
.badge.or{background:rgba(255,159,67,.12);border-color:rgba(255,159,67,.2);color:var(--or)}
.fu-score{display:flex;align-items:center;gap:14px;margin-bottom:16px;padding:14px;background:var(--bg);border-radius:10px;border:1px solid var(--bd)}
.fu-score-num{font-family:'Syne',sans-serif;font-size:2.4rem;font-weight:800;line-height:1}
.fu-notice{border-radius:8px;padding:12px 14px;margin-bottom:10px;border-left:3px solid}
.fu-notice.danger{background:rgba(255,87,87,.08);border-color:var(--rd)}
.fu-notice.warning{background:rgba(255,159,67,.08);border-color:var(--or)}
.fu-notice.info{background:rgba(87,214,255,.08);border-color:var(--bl)}
.fu-notice.success{background:rgba(184,255,87,.08);border-color:var(--ac)}
.fu-notice-hd{font-family:'Syne',sans-serif;font-weight:700;font-size:.85rem;margin-bottom:4px}
.fu-notice-body{font-size:.78rem;color:var(--mt);line-height:1.6;margin-bottom:6px}
.fu-notice-action{font-size:.78rem;color:var(--tx);font-weight:500}
.fu-foods{display:flex;flex-wrap:wrap;gap:5px;margin-top:8px}
.fu-food-tag{font-size:.68rem;padding:2px 8px;border-radius:12px;background:var(--bd);color:var(--mt);text-transform:capitalize}
.fu-section{margin-top:14px}
.fu-section-hd{font-family:'Syne',sans-serif;font-size:.72rem;text-transform:uppercase;letter-spacing:.05em;color:var(--mt);margin-bottom:8px}
.fu-item{font-size:.8rem;color:var(--tx);padding:6px 0;border-bottom:1px solid var(--bd);line-height:1.5}
.fu-meal-grid{display:grid;grid-template-columns:1fr 1fr;gap:6px}
.meal-safety-row{display:flex;flex-wrap:wrap;gap:6px;margin-top:8px}
.meal-safety-badge{flex:1;min-width:80px;padding:7px 9px;border-radius:7px;border:1px solid}
.fu-meal-card{background:var(--sf);border:1px solid var(--bd);border-radius:7px;padding:10px}
.fu-meal-name{font-family:'Syne',sans-serif;font-weight:700;font-size:.78rem;text-transform:capitalize;margin-bottom:3px}
.fu-meal-cal{font-size:.8rem;color:var(--ac);font-weight:500}
.fu-meal-macros{font-size:.68rem;color:var(--mt);margin-top:2px}
/* swap modal */
.modal-bg{display:none;position:fixed;inset:0;background:rgba(0,0,0,.7);z-index:100;align-items:center;justify-content:center}
.modal-bg.on{display:flex}
.modal{background:var(--sf);border:1px solid var(--bd);border-radius:var(--r);padding:24px;width:90%;max-width:560px;max-height:80vh;overflow-y:auto}
.modal-hd{font-family:'Syne',sans-serif;font-weight:800;font-size:1rem;margin-bottom:4px}
.modal-sub{font-size:.78rem;color:var(--mt);margin-bottom:16px}
.mg{display:grid;grid-template-columns:1fr 1fr;gap:8px}
.mc{background:var(--bg);border:1px solid var(--bd);border-radius:8px;padding:12px;cursor:pointer;transition:border .15s}
.mc:hover{border-color:var(--ac)}
.mc .mn{font-family:'Syne',sans-serif;font-weight:700;font-size:.82rem;text-transform:capitalize;margin-bottom:4px}
.mc .mca{color:var(--ac);font-size:.82rem}
.mc .mm{font-size:.7rem;color:var(--mt);margin-top:2px;line-height:1.6}
.modal-close{width:100%;padding:10px;background:transparent;border:1px solid var(--bd);color:var(--mt);border-radius:8px;cursor:pointer;font-family:'Syne',sans-serif;font-weight:700;font-size:.82rem;margin-top:14px}
.modal-close:hover{border-color:var(--rd);color:var(--rd)}
@media(max-width:600px){.g2,.g3,.mr,.mg{grid-template-columns:1fr}.mp.c4,.mp.c6{grid-template-columns:repeat(2,1fr)}.dis-grid{grid-template-columns:1fr 1fr}}
</style>
</head>
<body>
<div class="wrap">
  <h1>NutriGen <span>AI</span></h1>
  <p class="hero-sub">Enter your body metrics · select any health conditions · get a personalised meal plan</p>

  <!-- ── Step 1: Body Metrics + Measurements ──────────────────── -->
  <div class="card">
    <div class="ct">⚡ Step 1 — Body Metrics &amp; Measurements
      <span class="badge">BMR · BF% · Lean Mass</span>
    </div>
    <p class="ssub">Fill in all measurements you have for the most accurate results. More measurements = more accurate formulas. All fields use validated clinical equations — no external dataset needed.</p>

    <!-- Section A: Basic -->
    <div class="sec-lbl">👤 Basic Information</div>
    <div class="g3">
      <div><label>Age</label><input type="number" id="age" placeholder="e.g. 25" min="15" max="80"></div>
      <div><label>Gender</label>
        <select id="gender" onchange="onGenderChange()">
          <option value="male">Male</option>
          <option value="female">Female</option>
        </select>
      </div>
      <div><label>Activity Level</label>
        <select id="activity">
          <option value="sedentary">Sedentary ×1.2</option>
          <option value="light">Light ×1.375</option>
          <option value="moderate" selected>Moderate ×1.55</option>
          <option value="active">Active ×1.725</option>
          <option value="very_active">Very Active ×1.9</option>
        </select>
      </div>
    </div>
    <div class="g2">
      <div><label>Height (cm)</label><input type="number" id="height" placeholder="e.g. 175" min="120" max="230"></div>
      <div><label>Weight (kg)</label><input type="number" id="weight" placeholder="e.g. 70" min="30" max="250"></div>
    </div>
    <div class="fld"><label>Fitness Goal</label>
      <select id="goal">
        <option value="maintain_weight">Maintain Weight</option>
        <option value="lose_weight">Lose Weight (−500 kcal)</option>
        <option value="gain_weight">Gain Weight (+500 kcal)</option>
        <option value="build_muscle">Build Muscle (+300 kcal)</option>
      </select>
    </div>

    <div class="meas-sep"></div>

    <!-- Section B: Circumference -->
    <div class="sec-lbl">📏 Circumference Measurements
      <span class="sec-note">use a soft tape measure · cm</span>
    </div>
    <div class="meas-info">
      Unlocks <strong style="color:var(--bl)">US Navy BF%</strong> (±3–4% accuracy) and
      <strong style="color:var(--bl)">Katch-McArdle BMR</strong> (±5%). Also calculates
      waist-hip ratio and waist-height ratio for cardiovascular risk.
    </div>
    <div class="g3">
      <div>
        <label>Waist (cm)</label>
        <input type="number" id="waist" placeholder="e.g. 82" min="40" max="200">
        <div class="meas-tip">at navel, exhale normally</div>
      </div>
      <div>
        <label>Neck (cm)</label>
        <input type="number" id="neck" placeholder="e.g. 38" min="20" max="80">
        <div class="meas-tip">just below Adam's apple</div>
      </div>
      <div id="hipField">
        <label>Hip (cm) <span id="hipNote" style="font-size:.63rem;color:var(--or)">females · optional males</span></label>
        <input type="number" id="hip" placeholder="e.g. 96" min="40" max="200">
        <div class="meas-tip">widest point hips/buttocks</div>
      </div>
    </div>

    <div class="meas-sep"></div>

    <!-- Section C: Frame & shape -->
    <div class="sec-lbl">📐 Frame &amp; Shape Measurements
      <span class="sec-note">optional · unlocks more indicators</span>
    </div>
    <div class="meas-info">
      Used for frame size (Small/Medium/Large), ideal weight range (Hamwi),
      body shape classification, and muscle development ratios.
    </div>
    <div class="g3">
      <div>
        <label>Wrist (cm)</label>
        <input type="number" id="wrist" placeholder="e.g. 17.5" min="10" max="40" step="0.5">
        <div class="meas-tip">dominant hand, at wrist bone</div>
      </div>
      <div>
        <label>Shoulder Width (cm)</label>
        <input type="number" id="shoulder" placeholder="e.g. 118" min="60" max="180">
        <div class="meas-tip">widest point across shoulders</div>
      </div>
      <div>
        <label>Forearm (cm)</label>
        <input type="number" id="forearm" placeholder="e.g. 28" min="15" max="60">
        <div class="meas-tip">widest point of forearm</div>
      </div>
    </div>
    <div class="g2">
      <div>
        <label>Thigh (cm)</label>
        <input type="number" id="thigh" placeholder="e.g. 58" min="20" max="120">
        <div class="meas-tip">widest point upper thigh</div>
      </div>
      <div>
        <label>Calf (cm)</label>
        <input type="number" id="calf" placeholder="e.g. 38" min="15" max="80">
        <div class="meas-tip">widest point of calf</div>
      </div>
    </div>

    <button class="btn btn-g" onclick="runPredict()">Calculate My Body Composition</button>
    <div id="predictOut" class="out"></div>
  </div>

  <!-- ── Step 2: Health Conditions ────────────────────────────────── -->
  <div class="card">
    <div class="ct">🏥 Step 2 — Health Conditions <span class="badge or">Optional</span></div>
    <p class="ssub">Select any conditions you have. The meal plan will be filtered to only include foods that meet the nutritional thresholds for each condition — using only your existing nutrition data, no extra dataset needed.</p>
    <div id="disGrid" class="dis-grid">
      <div style="color:var(--mt);font-size:.8rem">Loading conditions…</div>
    </div>
    <div id="selBanner" class="sel-banner"></div>
  </div>

  <!-- ── Step 3: Generate Plan ─────────────────────────────────────── -->
  <div class="card">
    <div class="ct">🍽️ Step 3 — Generate Meal Plan <span class="badge bl">3–5 Meals</span></div>
    <p class="ssub">Generates a full day: breakfast, lunch, dinner and snacks. Each meal has 1–3 food items. Any selected health conditions are automatically applied.</p>
    <div class="g2">
      <div><label>Daily Calories (auto-filled from Step 1)</label>
        <input type="number" id="planCal" placeholder="e.g. 2200">
      </div>
      <div><label>Plan Variation</label>
        <select id="planSeed">
          <option value="0">Option A</option><option value="1">Option B</option>
          <option value="2">Option C</option><option value="3">Option D</option>
          <option value="99">Option E</option>
        </select>
      </div>
    </div>
    <button class="btn btn-b" onclick="runPlan()">Generate My Meal Plan</button>
    <div id="planOut" class="out"></div>
  </div>

  <!-- ── Step 4: End-of-Day Follow-Up ──────────────────────────────── -->
  <div class="card">
    <div class="ct">📋 End-of-Day Follow-Up <span class="badge or">After your day</span></div>
    <p class="ssub">
      Fill this in at the end of your day. Based on what actually happened —
      sleep, water, stress, activity and cravings — we give you a short notice
      on what to eat tonight and how to adjust tomorrow.
    </p>

    <div class="sec-lbl">How was your day?</div>
    <div class="g2">
      <div>
        <label>Sleep last night (hours)</label>
        <input type="number" id="fu_sleep" placeholder="e.g. 7" min="0" max="12" step="0.5">
        <div class="meas-tip">0–12 hours (23 hours is not accepted)</div>
      </div>
      <div>
        <label>Water intake today (liters)</label>
        <input type="number" id="fu_water" placeholder="e.g. 2.0" min="0" max="5" step="0.1">
        <div class="meas-tip">0–5 liters (0 is accepted — just woke up)</div>
      </div>
    </div>

    <div class="g2">
      <div>
        <label>Daily calorie target (auto-filled)</label>
        <input type="number" id="fu_daily_cal" placeholder="e.g. 2000">
        <div class="meas-tip">your total target from Step 1</div>
      </div>
      <div>
        <label>Calories eaten so far today</label>
        <input type="number" id="fu_eaten_cal" placeholder="e.g. 1400">
        <div class="meas-tip">breakfast + lunch + snacks combined</div>
      </div>
    </div>

    <div class="g2">
      <div>
        <label>Stress level today</label>
        <div class="scale-row" id="stressScale">
          <button class="scale-btn" onclick="setScale('stress',1,this)">1<span>Very Low</span></button>
          <button class="scale-btn" onclick="setScale('stress',2,this)">2<span>Low</span></button>
          <button class="scale-btn" onclick="setScale('stress',3,this)">3<span>Moderate</span></button>
          <button class="scale-btn" onclick="setScale('stress',4,this)">4<span>High</span></button>
          <button class="scale-btn" onclick="setScale('stress',5,this)">5<span>Very High</span></button>
        </div>
        <input type="hidden" id="fu_stress" value="0">
      </div>
      <div>
        <label>Physical effort today</label>
        <div class="scale-row" id="effortScale">
          <button class="scale-btn" onclick="setScale('effort',1,this)">1<span>Rest day</span></button>
          <button class="scale-btn" onclick="setScale('effort',2,this)">2<span>Light</span></button>
          <button class="scale-btn" onclick="setScale('effort',3,this)">3<span>Moderate</span></button>
          <button class="scale-btn" onclick="setScale('effort',4,this)">4<span>Hard</span></button>
          <button class="scale-btn" onclick="setScale('effort',5,this)">5<span>Intense</span></button>
        </div>
        <input type="hidden" id="fu_effort" value="0">
      </div>
    </div>

    <div class="fld">
      <label>Active cravings today</label>
      <div class="craving-row">
        <button class="craving-btn" id="crav_none"   onclick="setCraving('none')"  >😐 None</button>
        <button class="craving-btn" id="crav_sugar"  onclick="setCraving('sugar')" >🍬 Sugar</button>
        <button class="craving-btn" id="crav_salt"   onclick="setCraving('salt')"  >🧂 Salt</button>
      </div>
      <input type="hidden" id="fu_craving" value="none">
    </div>

    <button class="btn btn-or" onclick="runFollowup()">Get My Tonight &amp; Tomorrow Notice</button>
    <div id="followupOut" class="out"></div>
  </div>

</div>

<!-- ── Swap Modal ─────────────────────────────────────────────────── -->
<div id="modalBg" class="modal-bg" onclick="closeModal(event)">
  <div class="modal">
    <div class="modal-hd" id="modalTitle">Swap Meal</div>
    <div class="modal-sub" id="modalSub">Choose a replacement from meals that fit your conditions</div>
    <div class="mg" id="modalGrid"></div>
    <button class="modal-close" onclick="closeModal()">✕ Cancel</button>
  </div>
</div>

<script>
const $ = id => document.getElementById(id);
const show = id => { const el=$(id); el.className='out on'; return el; };
const fmt  = s  => (s||'').replace(/_/g,' ').replace(/\b\w/g,c=>c.toUpperCase());
const rnd  = v  => Math.round(v*10)/10;
const err  = e  => `<span class="err">⚠ ${e.message||e}</span>`;

async function post(url, body){
  const r = await fetch(url,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const d = await r.json();
  if(!d.success) throw new Error(d.message||'Request failed');
  return d;
}

/* ── macro pills ─────────────────────────────────────────── */
function pills(cal,p,c,f,fiber,sugar){
  const hasx = (fiber!=null&&fiber>0)||(sugar!=null&&sugar>0);
  const cls  = hasx?'mp c6':'mp c4';
  const extra= hasx
    ?`<div class="pill"><div class="v">${rnd(fiber||0)}g</div><div class="l">Fiber</div></div>
      <div class="pill"><div class="v">${rnd(sugar||0)}g</div><div class="l">Sugars</div></div>`:
    '';
  return `<div class="${cls}">
    <div class="pill"><div class="v">${rnd(cal)}</div><div class="l">kcal</div></div>
    <div class="pill"><div class="v">${rnd(p)}g</div><div class="l">Protein</div></div>
    <div class="pill"><div class="v">${rnd(c)}g</div><div class="l">Carbs</div></div>
    <div class="pill"><div class="v">${rnd(f)}g</div><div class="l">Fat</div></div>
    ${extra}
  </div>`;
}

/* ── disease chips ───────────────────────────────────────── */
let selectedDiseases = [];

async function loadDiseases(){
  try{
    const r = await fetch('/diseases/list');
    const d = await r.json();
    if(!d.success) return;
    const grid = $('disGrid');
    grid.innerHTML = '';
    d.diseases.forEach(dis=>{
      const chip = document.createElement('div');
      chip.className = 'dis-chip';
      chip.dataset.id = dis.id;
      chip.innerHTML = `<div class="di">${dis.icon}</div>
        <div class="dn">${dis.display_name}</div>
        <div class="dd">${dis.description}</div>`;
      chip.addEventListener('click',()=>toggleDisease(chip, dis));
      grid.appendChild(chip);
    });
  }catch(e){ console.error('diseases load failed',e); }
}
loadDiseases();

function toggleDisease(chip, dis){
  const idx = selectedDiseases.indexOf(dis.id);
  if(idx === -1){
    selectedDiseases.push(dis.id);
    chip.classList.add('sel');
  } else {
    selectedDiseases.splice(idx,1);
    chip.classList.remove('sel');
  }
  updateBanner();
}

function updateBanner(){
  const banner = $('selBanner');
  if(selectedDiseases.length === 0){
    banner.className='sel-banner'; return;
  }
  const names = [...document.querySelectorAll('.dis-chip.sel')].map(c=>c.querySelector('.dn').textContent);
  banner.className='sel-banner on';
  banner.innerHTML = `🏥 Active conditions: <strong>${names.join(', ')}</strong>
    — meal plan will be filtered automatically`;
}

/* ── gender change → show/hide hip note ─────────────────── */
function onGenderChange(){
  const female = $('gender').value === 'female';
  const note = $('hipNote');
  if(note) note.textContent = female ? 'required for Navy formula' : 'optional';
}

/* ── Step 1: Predict ─────────────────────────────────────── */
async function runPredict(){
  const box=show('predictOut');

  // ── Input validation ─────────────────────────────────────────────────────
  const age    = +$('age').value;
  const height = +$('height').value;
  const weight = +$('weight').value;

  const errors = [];
  if (!age    || age    < 15 || age    > 80)  errors.push('Age must be 15–80 years');
  if (!height || height < 120 || height > 230) errors.push('Height must be 120–230 cm');
  if (!weight || weight < 30  || weight > 250) errors.push('Weight must be 30–250 kg');

  // Validate circumference measurements if filled
  const waist = +($('waist')?.value||0);
  const neck  = +($('neck')?.value||0);
  const hip   = +($('hip')?.value||0);
  const wrist = +($('wrist')?.value||0);

  if (waist  && (waist  < 40  || waist  > 200)) errors.push('Waist must be 40–200 cm');
  if (neck   && (neck   < 20  || neck   > 80))  errors.push('Neck must be 20–80 cm');
  if (hip    && (hip    < 50  || hip    > 200))  errors.push('Hip must be 50–200 cm');
  if (wrist  && (wrist  < 10  || wrist  > 40))  errors.push('Wrist must be 10–40 cm');
  if (waist && neck && waist <= neck) errors.push('Waist must be larger than neck');
  if (hip && neck && (hip + waist) <= neck) errors.push('Hip + waist must be larger than neck');

  if (errors.length) {
    box.className = 'out on';
    box.innerHTML = `<div class="err">⚠ Please fix these inputs:<ul style="margin:6px 0 0 16px">
      ${errors.map(e=>`<li>${e}</li>`).join('')}</ul></div>`;
    return;
  }

  box.innerHTML='<span class="ld">Calculating body composition…</span>';
  try{
    // Collect all measurements — send only filled ones
    const val = id => { const v = $(id)?.value; return v ? +v : null; };

    const payload = {
      age:    val('age'),    gender: $('gender').value,
      height: val('height'), weight: val('weight'),
      activity_level: $('activity').value,
      fitness_goal:   $('goal').value,
      // circumference
      waist_cm:    val('waist'),
      neck_cm:     val('neck'),
      hip_cm:      val('hip'),
      // frame & shape
      wrist_cm:    val('wrist'),
      shoulder_cm: val('shoulder'),
      forearm_cm:  val('forearm'),
      thigh_cm:    val('thigh'),
      calf_cm:     val('calf'),
    };

    const d = await post('/predict', payload);
    $('planCal').value = d.daily_calories;
    // Auto-fill follow-up daily calories too
    if($('fu_daily_cal')) $('fu_daily_cal').value = d.daily_calories;
    lastMetrics = { bmr: d.bmr, lean_mass_kg: d.lean_mass_kg, body_fat_pct: d.body_fat_pct, gender: $('gender').value };

    // colour helpers
    const bmiColor = {'Underweight':'var(--bl)','Normal weight':'var(--ac)','Overweight':'var(--or)','Obese':'var(--rd)'}[d.bmi_category]||'var(--tx)';
    const bfColor  = {'Essential fat':'var(--bl)','Athletic':'var(--ac)','Fitness':'var(--ac)','Average':'var(--or)','Obese':'var(--rd)'}[d.body_fat_category]||'var(--tx)';
    const riskColor= {'Low':'var(--ac)','Moderate':'var(--or)','High':'var(--rd)','Healthy':'var(--ac)','Overweight':'var(--or)','Obese':'var(--rd)','Underweight':'var(--bl)'}

    // accuracy mode badge
    const isEnhanced = d.mode === 'enhanced';
    const modeBadge = `<div style="display:inline-flex;align-items:center;gap:6px;font-size:.68rem;padding:4px 10px;border-radius:20px;
      background:${isEnhanced?'rgba(87,214,255,.12)':'rgba(184,255,87,.08)'};
      border:1px solid ${isEnhanced?'rgba(87,214,255,.25)':'rgba(184,255,87,.18)'};
      color:${isEnhanced?'var(--bl)':'var(--ac)'};margin-bottom:14px">
      ${isEnhanced?'🔬 Enhanced accuracy (Navy + Katch-McArdle)':'📊 Basic accuracy (Deurenberg + Mifflin-St Jeor)'}
    </div>`;

    // core 4 pills
    let html = modeBadge;
    html += `<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px;margin-bottom:14px">
      <div class="pill"><div class="v" style="color:${bmiColor}">${d.bmi}</div><div class="l">BMI</div><div style="font-size:.6rem;color:${bmiColor};margin-top:2px">${d.bmi_category}</div></div>
      <div class="pill"><div class="v">${d.bmr}</div><div class="l">BMR kcal</div><div style="font-size:.6rem;color:var(--mt);margin-top:2px">at rest</div></div>
      <div class="pill"><div class="v" style="color:${bfColor}">${d.body_fat_pct}%</div><div class="l">Body Fat</div><div style="font-size:.6rem;color:${bfColor};margin-top:2px">${d.body_fat_category}</div></div>
      <div class="pill"><div class="v" style="color:var(--bl)">${d.lean_mass_kg}kg</div><div class="l">Lean Mass</div><div style="font-size:.6rem;color:var(--mt);margin-top:2px">${d.fat_mass_kg}kg fat</div></div>
    </div>`;

    // extra indicators when available
    const extras = [];
    if(d.whr)         extras.push(['WHR', d.whr, d.whr_risk,   riskColor[d.whr_risk]||'var(--tx)']);
    if(d.wthr)        extras.push(['WtHR', d.wthr, d.wthr_risk, riskColor[d.wthr_risk]||'var(--tx)']);
    if(d.frame_size)  extras.push(['Frame', d.frame_size, '', 'var(--tx)']);
    if(d.ideal_weight_kg) extras.push(['Ideal wt', d.ideal_weight_kg+'kg', '', 'var(--ac)']);
    if(d.body_shape)  extras.push(['Shape', d.body_shape, '', 'var(--bl)']);

    if(extras.length){
      html += `<div style="display:grid;grid-template-columns:repeat(${Math.min(extras.length,5)},1fr);gap:8px;margin-bottom:14px">`;
      extras.forEach(([lbl,val,sub,col])=>{
        html += `<div class="pill"><div class="v" style="color:${col};font-size:.9rem">${val}</div><div class="l">${lbl}</div>${sub?`<div style="font-size:.6rem;color:${col};margin-top:2px">${sub}</div>`:''}</div>`;
      });
      html += '</div>';
    }

    // Daily macro targets
    html += `<div style="font-family:Syne,sans-serif;font-size:.72rem;text-transform:uppercase;color:var(--mt);letter-spacing:.05em;margin-bottom:8px">
      Daily Targets — ${d.daily_calories} kcal &nbsp;·&nbsp; TDEE ${d.tdee} kcal
    </div>`;
    html += pills(d.daily_calories, d.macros.protein_g, d.macros.carbs_g, d.macros.fat_g);
    html += `<hr class="divider">
    <div style="font-size:.74rem;color:var(--mt);line-height:1.9">
      <span style="color:var(--tx)">Protein:</span> ${d.macros.protein_g}g
        <span style="color:var(--mt)">(${d.macros.protein_per_kg_lean}g/kg × ${d.lean_mass_kg}kg lean)</span><br>
      <span style="color:var(--tx)">Carbs:</span> ${d.macros.carbs_g}g &nbsp;·&nbsp;
      <span style="color:var(--tx)">Fat:</span> ${d.macros.fat_g}g
    </div>
    <p class="tip" style="margin-top:10px">✅ Calories auto-filled below — select conditions then Generate.</p>`;

    box.innerHTML = html;
  }catch(e){box.innerHTML=err(e);}
}

/* ── Step 3: Generate Plan ───────────────────────────────── */
let currentPlan = null;
let currentDiseaseIds = [];
let currentGoal = 'maintain_weight';
let lastMetrics = {};
let lastFollowupScore = null;   // yesterday's score — drives health mode

async function runPlan(overrideFollowupScore){
  const box=show('planOut');
  box.innerHTML='<span class="ld">Building your meal plan…</span>';
  try{
    const cal=parseFloat($('planCal').value);
    if(!cal) throw new Error('Enter daily calories (or run Step 1 first).');
    currentDiseaseIds = [...selectedDiseases];
    currentGoal = $('goal').value;

    // Use override if passed (from recovery button), else use stored score
    const fuScore = overrideFollowupScore !== undefined
      ? overrideFollowupScore
      : lastFollowupScore;

    const d = await post('/meal-plan/generate',{
      daily_calories:  cal,
      bmr:             lastMetrics.bmr          || cal / 1.55,
      lean_mass_kg:    lastMetrics.lean_mass_kg || 0,
      body_fat_pct:    lastMetrics.body_fat_pct || 0,
      gender:          lastMetrics.gender       || $('gender').value,
      goal:            currentGoal,
      disease_ids:     currentDiseaseIds,
      followup_score:  fuScore,
      seed:            parseInt($('planSeed').value)
    });
    currentPlan = d;
    box.innerHTML = renderPlan(d);
  }catch(e){box.innerHTML=err(e);}
}

async function runRecoveryPlan(score){
  // Scroll to plan card
  $('planOut').scrollIntoView({behavior:'smooth'});
  await runPlan(score);
}

function renderPlan(d){
  let html = '';

  // Disease warnings block
  if(d.disease_info && d.disease_info.warnings.length){
    html+=`<div class="dwarn">
      <div class="dwarn-hd">🏥 Conditions applied: ${d.disease_info.display_names.join(' · ')}</div>
      <ul>${d.disease_info.warnings.map(w=>`<li>${w}</li>`).join('')}</ul>
    </div>`;
  }

  // Meals
  d.meals.forEach((meal,mi)=>{
    const t=meal.totals;
    const emoji={breakfast:'🌅',lunch:'☀️',dinner:'🌙',snack:'🍎'}[meal.meal_type]||'🍽️';
    html+=`<div class="pm" id="meal-${mi}">
      <div class="pm-hd"><span>${emoji} ${meal.meal_name}</span>
        <span class="pm-cal">${rnd(t.calories)} kcal</span>
      </div>`;

    meal.foods.forEach((f,fi)=>{
      html+=`<div class="fr">
        <div>
          <div class="fn">${f.display_name}
            <button class="swap-btn" onclick="openSwap(${mi},${fi},'${f.name}',${rnd(f.calories)})">↔ swap</button>
          </div>
          <div style="font-size:.8rem;color:var(--ac);font-weight:600;margin-top:2px">${f.serving_label||f.serving_g+'g'}</div>
          <div class="fm">P ${f.protein_g}g · C ${f.carbohydrates_g}g · F ${f.fats_g}g${f.fiber_g>0?` · Fiber ${f.fiber_g}g`:''}</div>
        </div>
        <div class="fc">${f.calories} kcal</div>
      </div>`;
    });

    // Meal total row
    html+=`<div style="margin-top:8px;padding-top:8px;border-top:1px dashed var(--bd);font-size:.72rem;color:var(--mt)">
      Meal total — P ${t.protein_g}g · C ${t.carbohydrates_g}g · F ${t.fats_g}g · Na ${rnd(t.sodium_mg)}mg
    </div>`;

    // ── Per-meal disease safety indicators ────────────────────────────────
    if(meal.safety && Object.keys(meal.safety).length){
      html+=`<div class="meal-safety-row">`;
      Object.entries(meal.safety).forEach(([key, s])=>{
        const safe    = s.safe;
        const col     = safe ? 'var(--ac)' : 'var(--rd)';
        const bgCol   = safe ? 'rgba(184,255,87,.07)' : 'rgba(255,87,87,.08)';
        const bdCol   = safe ? 'rgba(184,255,87,.18)' : 'rgba(255,87,87,.2)';
        const tick    = safe ? '✅' : '⚠️';
        const barPct  = Math.min(s.pct, 100);
        const barCol  = safe ? 'var(--ac)' : 'var(--rd)';
        html+=`<div class="meal-safety-badge" style="background:${bgCol};border-color:${bdCol}">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:3px">
            <span style="font-size:.65rem;color:var(--mt)">${s.icon} ${s.label}</span>
            <span style="font-size:.65rem;color:${col};font-weight:700">${tick}</span>
          </div>
          <div style="font-size:.78rem;font-weight:700;color:${col}">${s.value}${s.unit}</div>
          <div style="font-size:.6rem;color:var(--mt)">limit ${s.limit}${s.unit}</div>
          <div style="background:var(--bd);border-radius:3px;height:3px;margin-top:4px;overflow:hidden">
            <div style="width:${barPct}%;height:100%;background:${barCol};border-radius:3px"></div>
          </div>
        </div>`;
      });
      html+=`</div>`;
    }

    html+=`</div>`;
  });

  // Daily totals
  const dt=d.daily_totals;
  const mt=d.meta.macro_targets||{};

  function coverBar(actual, target, label, unit='g'){
    const pct = Math.min(Math.round(actual/Math.max(target,1)*100), 120);
    const color = pct >= 90 && pct <= 110 ? 'var(--ac)' : pct < 90 ? 'var(--or)' : 'var(--bl)';
    return `<div style="margin-bottom:8px">
      <div style="display:flex;justify-content:space-between;font-size:.72rem;margin-bottom:3px">
        <span style="color:var(--mt)">${label}</span>
        <span><strong style="color:${color}">${rnd(actual)}${unit}</strong>
          <span style="color:var(--mt)"> / ${rnd(target)}${unit} target (${pct}%)</span>
        </span>
      </div>
      <div style="background:var(--bd);border-radius:4px;height:5px;overflow:hidden">
        <div style="width:${Math.min(pct,100)}%;height:100%;background:${color};border-radius:4px;transition:width .4s"></div>
      </div>
    </div>`;
  }

  html+=`<div class="ptot">
    <div class="ptot-hd">📊 Daily Totals vs Targets</div>
    ${pills(dt.calories,dt.protein_g,dt.carbohydrates_g,dt.fats_g,dt.fiber_g,dt.sugars_g)}
    <hr class="divider">
    ${coverBar(dt.protein_g,       dt.protein_target_g||0,  'Protein')}
    ${coverBar(dt.carbohydrates_g, dt.carbs_target_g||0,    'Carbohydrates')}
    ${coverBar(dt.fats_g,          dt.fat_target_g||0,      'Fat')}
    <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;font-size:.75rem;margin-top:10px">
      <div><span style="color:var(--mt)">Protein %</span><br><strong>${dt.protein_pct}%</strong></div>
      <div><span style="color:var(--mt)">Carbs %</span><br><strong>${dt.carbs_pct}%</strong></div>
      <div><span style="color:var(--mt)">Fat %</span><br><strong>${dt.fats_pct}%</strong></div>
    </div>
  </div>`;

  const m=d.meta;
  const leanTag = m.lean_mass_kg
    ? ` · <span style="color:var(--bl)">Protein anchored to ${m.lean_mass_kg}kg lean mass</span>`
    : '';
  const healthTag =
    m.health_mode === 'strict'   ? ` · <span style="color:var(--or)">🎯 Strict mode — excellent foods only (score ≥ 4.0)</span>` :
    m.health_mode === 'quality'  ? ` · <span style="color:var(--ac)">⭐ Quality mode — excellent & good foods (score ≥ 3.5)</span>` :
    m.health_mode === 'balanced' ? ` · <span style="color:var(--bl)">✨ Balanced mode — no junk food (score ≥ 3.0)</span>` :
    m.health_mode === 'recovery' ? ` · <span style="color:var(--or)">🔄 Recovery mode — clean foods only (score ≥ 3.5)</span>` :
    m.health_mode === 'careful'  ? ` · <span style="color:var(--bl)">🔵 Careful mode — cleaner foods (score ≥ 3.0)</span>` : '';
  html+=`<p class="tip">${m.meal_count} meals · ${m.total_food_items} food items · Target ${m.adjusted_calories} kcal
    ${m.diseases_active?` · <span style="color:var(--or)">🏥 conditions active</span>`:''}${leanTag}${healthTag}</p>`;
  return html;
}

/* ── Swap (meal-based, inside plan) ─────────────────────── */
let swapContext = null;

async function openSwap(mealIdx, foodIdx, currentName, currentCal){
  swapContext = { mealIdx, foodIdx, currentName };

  const slotType   = currentPlan?.meals[mealIdx]?.meal_type || 'any';
  const minScore   = currentPlan?.meta?.min_health_score || 3.5;
  const thisMeal   = currentPlan?.meals[mealIdx];

  // Foods already in this meal (exclude from swap suggestions)
  const mealFoods  = (thisMeal?.foods || []).map(f => f.name);

  // Macros of the food being replaced (for similarity scoring)
  const thisFood   = thisMeal?.foods[foodIdx] || {};
  const macroTarget = {
    protein_g:       thisFood.protein_g       || 0,
    carbohydrates_g: thisFood.carbohydrates_g || 0,
    fats_g:          thisFood.fats_g          || 0,
  };

  // Totals of ALL OTHER foods in this meal (excluding the one being swapped)
  // Used for cumulative disease threshold check
  const otherFoodTotals = {
    carbohydrates_g: 0, sugars_g: 0, sodium_mg: 0,
    fats_g: 0, calories: 0, protein_g: 0,
  };
  (thisMeal?.foods || []).forEach((f, i) => {
    if(i === foodIdx) return; // skip the one being swapped
    otherFoodTotals.carbohydrates_g += f.carbohydrates_g || 0;
    otherFoodTotals.sugars_g        += f.sugars_g        || 0;
    otherFoodTotals.sodium_mg       += f.sodium_mg       || 0;
    otherFoodTotals.fats_g          += f.fats_g          || 0;
    otherFoodTotals.calories        += f.calories        || 0;
    otherFoodTotals.protein_g       += f.protein_g       || 0;
  });

  // Disease per-meal thresholds from plan meta — for cumulative validation
  const diseaseMealThresholds = currentPlan?.meta?.meal_thresholds || {};

  // Cap target calories at the disease meal calorie limit if one exists
  const diseaseMealCap = currentPlan?.meta?.disease_cal_cap || null;
  const swapTargetCal  = diseaseMealCap
    ? Math.min(currentCal, diseaseMealCap)
    : currentCal;

  $('modalTitle').textContent = `Swap "${fmt(currentName)}"`;
  $('modalSub').textContent   = `${fmt(slotType)} slot · ${rnd(swapTargetCal)} kcal`
    + (diseaseMealCap ? ` · capped at ${rnd(diseaseMealCap)} kcal` : '')
    + ` · P${rnd(macroTarget.protein_g)}g C${rnd(macroTarget.carbohydrates_g)}g F${rnd(macroTarget.fats_g)}g`;
  $('modalGrid').innerHTML    = '<span class="ld">Loading alternatives…</span>';
  $('modalBg').className      = 'modal-bg on';

  try{
    const d = await post('/meals/swap',{
      meal_name:              currentName,
      slot_type:              slotType,
      disease_ids:            currentDiseaseIds,
      target_calories:        swapTargetCal,
      macro_target:           macroTarget,
      current_meal_foods:     mealFoods,
      current_meal_totals:    otherFoodTotals,         // NEW: other foods in meal
      disease_meal_thresholds: diseaseMealThresholds,  // NEW: per-meal limits
      min_health_score:       minScore,
      body_fat_pct:           lastMetrics.body_fat_pct || 0,
      gender:                 lastMetrics.gender || $('gender').value,
      goal:                   currentGoal,
      top_n: 10
    });
    let html='';
    d.alternatives.forEach(alt=>{
      const sc   = alt.health_score || 0;
      const safe = alt.swap_safe !== false;
      const scoreColor = sc >= 4.5 ? 'var(--ac)' : sc >= 3.5 ? 'var(--bl)' : 'var(--mt)';

      // Threshold safety badges
      let badges = '';
      if(alt.threshold_status && Object.keys(alt.threshold_status).length){
        badges = `<div style="display:flex;gap:4px;flex-wrap:wrap;margin-top:4px">`;
        Object.entries(alt.threshold_status).forEach(([k,s])=>{
          const bc = s.safe?'rgba(184,255,87,.1)':'rgba(255,87,87,.1)';
          const tc = s.safe?'var(--ac)':'var(--rd)';
          badges += `<span style="font-size:.6rem;padding:2px 6px;border-radius:4px;background:${bc};color:${tc}">
            ${s.safe?'✅':'❌'} ${k}: ${s.value}/${s.limit}</span>`;
        });
        badges += '</div>';
      }

      // Projected new meal total after this swap
      let projRow = '';
      if(alt.new_meal_totals){
        const nt = alt.new_meal_totals;
        projRow = `<div style="font-size:.63rem;color:var(--mt);margin-top:4px;border-top:1px solid var(--bd);padding-top:4px">
          New meal: ${rnd(nt.calories)} kcal · C ${rnd(nt.carbohydrates_g)}g · P ${rnd(nt.protein_g)}g · F ${rnd(nt.fats_g)}g
        </div>`;
      }

      const click = safe ? `onclick="confirmSwap('${alt.name}', ${rnd(currentCal)})"` : '';
      const cardStyle = safe ? '' : 'opacity:.55;border-color:var(--rd);cursor:not-allowed';
      const matchPct  = alt.calorie_match_pct || 0;
      const matchCol  = matchPct >= 95 ? 'var(--ac)' : matchPct >= 85 ? 'var(--bl)' : 'var(--rd)';
      const capNote   = alt.cap_limited
        ? `<div style="font-size:.6rem;color:var(--mt);margin-top:2px">⚠ Portion-capped — ${matchPct}% calorie match</div>` : '';

      // Macro diff vs original (show +/- change)
      let diffRow = '';
      if(alt.macro_diff){
        const md = alt.macro_diff;
        const fmt = (v) => v > 0 ? `+${v}` : `${v}`;
        const colOf = (v) => Math.abs(v) < 5 ? 'var(--ac)' : Math.abs(v) < 15 ? 'var(--bl)' : 'var(--rd)';
        diffRow = `<div style="font-size:.6rem;color:var(--mt);margin-top:3px;border-top:1px solid var(--bd);padding-top:3px">
          vs original: kcal <span style="color:${colOf(md.calories)}">${fmt(rnd(md.calories))}</span>
          · P <span style="color:${colOf(md.protein_g)}">${fmt(rnd(md.protein_g))}g</span>
          · C <span style="color:${colOf(md.carbohydrates_g)}">${fmt(rnd(md.carbohydrates_g))}g</span>
          · F <span style="color:${colOf(md.fats_g)}">${fmt(rnd(md.fats_g))}g</span>
        </div>`;
      }

      html += `<div class="mc" ${click} style="${cardStyle}">
        <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:6px">
          <div class="mn">${fmt(alt.name)}</div>
          <div style="font-size:.65rem;display:flex;gap:5px;align-items:center">
            <span style="color:${matchCol};font-weight:600">${matchPct}%</span>
            <span style="color:${scoreColor}">★ ${sc}</span>
          </div>
        </div>
        <div class="mca">${rnd(alt.calories)} kcal · ${alt.serving_label||alt.serving_g+'g'}</div>
        <div class="mm">P:${rnd(alt.protein_g||0)}g · C:${rnd(alt.carbohydrates_g||0)}g · F:${rnd(alt.fats_g||0)}g</div>
        ${capNote}${diffRow}${badges}${projRow}
        ${!safe?'<div style="font-size:.63rem;color:var(--rd);margin-top:3px">⚠ Exceeds medical limit — blocked</div>':''}
      </div>`;
    });
    if(!html) html='<p style="color:var(--mt);font-size:.8rem">No suitable alternatives found.</p>';
    $('modalGrid').innerHTML = html;
  }catch(e){ $('modalGrid').innerHTML=err(e); }
}

function confirmSwap(newName, calTarget){
  if(!swapContext || !currentPlan) return;
  const {mealIdx, foodIdx} = swapContext;

  fetch('/meals/info?name='+encodeURIComponent(newName)+'&target_calories='+(calTarget||0))
    .then(r=>r.json())
    .then(d=>{
      if(d.success && currentPlan){
        currentPlan.meals[mealIdx].foods[foodIdx] = d.food;
        // Recompute meal totals
        const foods = currentPlan.meals[mealIdx].foods;
        const t = foods.reduce((acc,f)=>({
          calories:        acc.calories        + f.calories,
          protein_g:       acc.protein_g       + f.protein_g,
          carbohydrates_g: acc.carbohydrates_g + f.carbohydrates_g,
          fats_g:          acc.fats_g          + f.fats_g,
          fiber_g:         acc.fiber_g         + f.fiber_g,
          sugars_g:        acc.sugars_g        + f.sugars_g,
          sodium_mg:       acc.sodium_mg       + f.sodium_mg,
        }), {calories:0,protein_g:0,carbohydrates_g:0,fats_g:0,fiber_g:0,sugars_g:0,sodium_mg:0});
        Object.keys(t).forEach(k=>t[k]=rnd(t[k]));
        currentPlan.meals[mealIdx].totals = t;
        // Recompute daily totals
        const allFoods = currentPlan.meals.flatMap(m=>m.foods);
        const dt = allFoods.reduce((acc,f)=>({
          calories:        acc.calories        + f.calories,
          protein_g:       acc.protein_g       + f.protein_g,
          carbohydrates_g: acc.carbohydrates_g + f.carbohydrates_g,
          fats_g:          acc.fats_g          + f.fats_g,
          fiber_g:         acc.fiber_g         + f.fiber_g,
          sugars_g:        acc.sugars_g        + f.sugars_g,
          sodium_mg:       acc.sodium_mg       + f.sodium_mg,
        }), {calories:0,protein_g:0,carbohydrates_g:0,fats_g:0,fiber_g:0,sugars_g:0,sodium_mg:0});
        const cal = Math.max(dt.calories, 1);
        dt.protein_pct  = rnd(dt.protein_g * 4 / cal * 100);
        dt.carbs_pct    = rnd(dt.carbohydrates_g * 4 / cal * 100);
        dt.fats_pct     = rnd(dt.fats_g * 9 / cal * 100);
        Object.keys(dt).forEach(k=>dt[k]=rnd(dt[k]));
        currentPlan.daily_totals = dt;
        $('planOut').innerHTML = renderPlan(currentPlan);
      }
      closeModal();
    })
    .catch(()=>closeModal());
}

function closeModal(e){
  if(e && e.target !== $('modalBg')) return;
  $('modalBg').className='modal-bg';
  swapContext=null;
}

/* ── Follow-up controls ──────────────────────────────────── */
let _stress = 0, _effort = 0, _craving = 'none';

function setScale(type, val, btn){
  const prefix  = type === 'stress' ? 'stressScale' : 'effortScale';
  const inputId = type === 'stress' ? 'fu_stress'   : 'fu_effort';
  document.querySelectorAll(`#${prefix} .scale-btn`).forEach(b=>b.classList.remove('active'));
  btn.classList.add('active');
  $(inputId).value = val;
  if(type==='stress') _stress=val; else _effort=val;
}

function setCraving(val){
  ['none','sugar','salt'].forEach(v=>{
    const el=$(`crav_${v}`);
    if(el) el.classList.toggle('active', v===val);
  });
  $('fu_craving').value = val;
  _craving = val;
}

document.addEventListener('DOMContentLoaded',()=>{
  const el=$('crav_none');
  if(el) el.classList.add('active');
});

/* ── Follow-up submit ────────────────────────────────────── */
async function runFollowup(){
  const box = show('followupOut');
  box.innerHTML = '<span class="ld">Analysing your day…</span>';

  const sleepRaw  = parseFloat($('fu_sleep')?.value);
  const waterRaw  = $('fu_water')?.value !== '' && $('fu_water')?.value !== undefined
    ? parseFloat($('fu_water').value) : null;

  // Enforce hard limits before sending to backend
  const sleep = isNaN(sleepRaw) ? null : Math.min(sleepRaw, 12);
  const water = waterRaw === null ? null : Math.min(waterRaw, 5);

  if(sleep === null || isNaN(sleep)){
    box.innerHTML = err({message:'Please fill in sleep hours (0–12).'});
    return;
  }
  if(water === null){
    box.innerHTML = err({message:'Please fill in water intake (0–5 liters).'});
    return;
  }
  if(sleepRaw > 12){
    box.innerHTML = err({message:`Sleep cannot exceed 12 hours (you entered ${sleepRaw}h). Please correct.`});
    return;
  }
  if(waterRaw > 5){
    box.innerHTML = err({message:`Water cannot exceed 5 liters (you entered ${waterRaw}L). Please correct.`});
    return;
  }
  const stress    = parseInt($('fu_stress')?.value   || '0');
  const effort    = parseInt($('fu_effort')?.value   || '0');
  const craving   = $('fu_craving')?.value            || 'none';
  const dailyCal  = parseFloat($('fu_daily_cal')?.value || '0');
  const eatenCal  = parseFloat($('fu_eaten_cal')?.value || '0');

  if(stress === 0 || effort === 0){
    box.innerHTML = err({message:'Please select a stress level and physical effort level.'});
    return;
  }

  try{
    const d = await post('/followup/analyze',{
      sleep_hours:     sleep,
      water_liters:    water,
      stress_level:    stress,
      physical_effort: effort,
      craving:         craving,
      daily_calories:  dailyCal  || (lastMetrics.bmr ? lastMetrics.bmr * 1.55 : 2000),
      calories_eaten:  eatenCal  || 0,
    });

    const sc = d.score;
    const scColor = sc>=85?'var(--ac)': sc>=65?'var(--bl)': sc>=45?'var(--or)':'var(--rd)';

    const remaining = d.remaining_cal || 0;

    let html = `
      <div class="fu-score">
        <div class="fu-score-num" style="color:${scColor}">${sc}</div>
        <div>
          <div style="font-family:Syne,sans-serif;font-weight:700;font-size:.9rem">${d.score_label}</div>
          <div style="font-size:.78rem;color:var(--mt);margin-top:3px">${d.summary}</div>
          ${remaining > 0 ? `<div style="font-size:.72rem;color:var(--bl);margin-top:4px">
            Remaining budget: <strong>${remaining} kcal</strong>
          </div>` : ''}
        </div>
      </div>`;

    // Notices with real meal recommendations
    d.notices.forEach(n=>{
      let recsHtml = '';

      // Helper: render a single food suggestion card with portion info
      const foodCard = (m) => {
        const portion  = m.serving_label || (m.serving_g ? m.serving_g + 'g' : '1 serving');
        const cal      = Math.round(m.calories || 0);
        const prot     = (m.protein_g  ?? m.protein  ?? 0).toFixed(1);
        const carb     = (m.carbohydrates_g ?? m.carbohydrates ?? 0).toFixed(1);
        const fat      = (m.fats_g     ?? m.fats     ?? 0).toFixed(1);
        const fiber    = m.fiber_g ? ` · Fi ${parseFloat(m.fiber_g).toFixed(1)}g` : '';
        return `<div class="fu-meal-card">
          <div class="fu-meal-name">${m.display_name}</div>
          <div class="fu-meal-cal" style="color:var(--ac)">${portion} · ${cal} kcal</div>
          <div class="fu-meal-macros">P ${prot}g · C ${carb}g · F ${fat}g${fiber}</div>
        </div>`;
      };

      if(n.dinner_recs && n.dinner_recs.length){
        recsHtml += `<div style="margin-top:10px">
          <div style="font-size:.68rem;text-transform:uppercase;letter-spacing:.04em;color:var(--mt);margin-bottom:6px">🍽️ Suggested dinner</div>
          <div class="fu-meal-grid">`;
        n.dinner_recs.forEach(m=>{ recsHtml += foodCard(m); });
        recsHtml += '</div></div>';
      }

      if(n.snack_recs && n.snack_recs.length){
        recsHtml += `<div style="margin-top:8px">
          <div style="font-size:.68rem;text-transform:uppercase;letter-spacing:.04em;color:var(--mt);margin-bottom:6px">🍎 Suggested snack</div>
          <div class="fu-meal-grid">`;
        n.snack_recs.forEach(m=>{ recsHtml += foodCard(m); });
        recsHtml += '</div></div>';
      }

      html += `<div class="fu-notice ${n.level}">
        <div class="fu-notice-hd">${n.icon} ${n.title}</div>
        <div class="fu-notice-body">${n.body}</div>
        <div class="fu-notice-action">→ ${n.action}</div>
        ${recsHtml}
      </div>`;
    });

    // Tonight & Tomorrow
    if(d.tonight && d.tonight.length){
      html += `<div class="fu-section">
        <div class="fu-section-hd">🌙 Tonight</div>
        ${d.tonight.map(t=>`<div class="fu-item">${t}</div>`).join('')}
      </div>`;
    }
    if(d.tomorrow && d.tomorrow.length){
      html += `<div class="fu-section">
        <div class="fu-section-hd">☀️ Tomorrow</div>
        ${d.tomorrow.map(t=>`<div class="fu-item">${t}</div>`).join('')}
      </div>`;
    }

    // Calorie note
    if(d.calorie_adjust !== 0){
      const sign = d.calorie_adjust > 0 ? '+' : '';
      const col  = d.calorie_adjust > 0 ? 'var(--bl)' : 'var(--ac)';
      html += `<div style="margin-top:12px;font-size:.78rem;color:var(--mt);
        padding:10px;background:var(--bg);border-radius:8px;border:1px solid var(--bd)">
        📊 Suggested calorie adjustment for tomorrow:
        <strong style="color:${col}">${sign}${d.calorie_adjust} kcal</strong>
        from your usual target
      </div>`;
    }

    // Store followup score for next plan
    lastFollowupScore = d.score;

    // Recovery plan button if day was bad
    if(d.score < 70){
      const modeLabel = d.score < 50
        ? '🔄 Generate Recovery Plan (health foods only)'
        : '🔄 Generate Careful Plan (cleaner foods)';
      const modeDesc = d.score < 50
        ? 'Score below 50 — tomorrow\'s plan will use only high-quality foods (score ≥ 3.5)'
        : 'Score below 70 — tomorrow\'s plan will prefer cleaner options (score ≥ 3.0)';
      html += `<div style="margin-top:14px;padding:14px;background:rgba(255,159,67,.07);
        border:1px solid rgba(255,159,67,.2);border-radius:8px">
        <div style="font-size:.78rem;color:var(--or);margin-bottom:8px">${modeDesc}</div>
        <button class="btn btn-or" style="margin-top:0"
          onclick="runRecoveryPlan(${d.score})">${modeLabel}</button>
      </div>`;
    } else {
      html += `<div style="margin-top:10px;font-size:.78rem;color:var(--ac)">
        ✅ Great day! Your plan tomorrow stays the same.
      </div>`;
    }

    box.innerHTML = html;
  }catch(e){ box.innerHTML = err(e); }
}
</script>
</body>
</html>
"""

# ═════════════════════════════════════════════════════════════════════════════
# Helpers
# Two accuracy modes:
#   MODE 1 — Basic    : only age, gender, weight, height
#               BMR  → Mifflin-St Jeor   (±10%)
#               BF%  → Deurenberg        (±3–5%)
#
#   MODE 2 — Enhanced : + waist, neck (+ hip for females)
#               BMR  → Katch-McArdle     (±5%)   uses lean mass
#               BF%  → US Navy           (±3–4%) uses body shape
# ═════════════════════════════════════════════════════════════════════════════
import math as _math

def calculate_bmi(w, h):
    return round(w / (h / 100) ** 2, 2)

# ── BMR ───────────────────────────────────────────────────────────────────────
def bmr_mifflin(age, gender, w, h):
    """Mifflin-St Jeor. Best formula using weight+height only. ±10%."""
    base = 10 * w + 6.25 * h - 5 * age
    return round(base + 5 if gender == "male" else base - 161, 2)

def bmr_katch_mcardle(lean_mass_kg):
    """Katch-McArdle. Most accurate BMR formula. Needs lean mass. ±5%."""
    return round(370 + 21.6 * lean_mass_kg, 2)

# ── Body Fat % ────────────────────────────────────────────────────────────────
def bf_deurenberg(bmi, age, gender):
    """
    Deurenberg (1991). Uses only BMI + age + gender.
    Mean error vs DEXA: ~1–3% in validation.
    Formula: BF% = (1.20 × BMI) + (0.23 × age) − (10.8 × sex) − 5.4
    """
    sex = 1 if gender == "male" else 0
    bf  = (1.20 * bmi) + (0.23 * age) - (10.8 * sex) - 5.4
    return round(max(3.0, min(bf, 60.0)), 1)

def bf_navy(gender, height_cm, waist_cm, neck_cm, hip_cm=None):
    """
    US Navy circumference method (Hodgdon & Beckett 1984).
    Inputs in cm — converted internally to inches.
    Males  : needs height, waist, neck.
    Females: needs height, waist, neck, hip.
    Mean error vs DEXA: ±3–4%.
    """
    def cm_to_in(x): return x / 2.54

    h = cm_to_in(height_cm)
    w = cm_to_in(waist_cm)
    n = cm_to_in(neck_cm)

    if gender == "male":
        diff = w - n
        if diff <= 0:
            return None
        bf = 86.010 * _math.log10(diff) - 70.041 * _math.log10(h) + 36.76
    else:
        if hip_cm is None:
            return None
        hip = cm_to_in(hip_cm)
        diff = w + hip - n
        if diff <= 0:
            return None
        bf = 163.205 * _math.log10(diff) - 97.684 * _math.log10(h) - 78.387

    return round(max(3.0, min(bf, 60.0)), 1)

# ── Classification ────────────────────────────────────────────────────────────
def bmi_category(bmi):
    if bmi < 18.5: return "Underweight"
    if bmi < 25.0: return "Normal weight"
    if bmi < 30.0: return "Overweight"
    return "Obese"

def body_fat_category(bf_pct, gender):
    if gender == "male":
        if bf_pct < 6:  return "Essential fat"
        if bf_pct < 14: return "Athletic"
        if bf_pct < 18: return "Fitness"
        if bf_pct < 25: return "Average"
        return "Obese"
    else:
        if bf_pct < 14: return "Essential fat"
        if bf_pct < 21: return "Athletic"
        if bf_pct < 25: return "Fitness"
        if bf_pct < 32: return "Average"
        return "Obese"

# ── Macros ────────────────────────────────────────────────────────────────────
def calculate_macros(daily_calories, lean_mass_kg, goal, body_fat_pct):
    """
    Protein anchored to lean body mass (not total weight).
    g/kg lean mass targets:
      lose_weight   → 2.2 g/kg  (muscle preservation in deficit)
      build_muscle  → 2.4 g/kg  (hypertrophy support)
      gain_weight   → 2.0 g/kg
      maintain      → 1.8 g/kg
    Fat: 25% if lean (BF <15%), else 30%.
    Carbs: fill the remainder.
    """
    PROTEIN_PER_KG = {
        "lose_weight":     2.2,
        "maintain_weight": 1.8,
        "gain_weight":     2.0,
        "build_muscle":    2.4,
    }
    prot_per_kg = PROTEIN_PER_KG.get(goal, 1.8)
    protein_g   = round(lean_mass_kg * prot_per_kg, 1)
    protein_cal = protein_g * 4

    fat_pct  = 0.25 if body_fat_pct < 15 else 0.30
    fat_g    = round(daily_calories * fat_pct / 9, 1)
    fat_cal  = fat_g * 9

    carbs_cal = max(daily_calories - protein_cal - fat_cal, 0)
    carbs_g   = round(carbs_cal / 4, 1)

    return {
        "protein_g":           protein_g,
        "carbs_g":             carbs_g,
        "fat_g":               fat_g,
        "protein_per_kg_lean": prot_per_kg,
        "protein_pct":         round(protein_cal / max(daily_calories, 1) * 100, 1),
        "carbs_pct":           round(carbs_cal   / max(daily_calories, 1) * 100, 1),
        "fat_pct":             round(fat_cal     / max(daily_calories, 1) * 100, 1),
    }


# ═════════════════════════════════════════════════════════════════════════════
# Routes
# ═════════════════════════════════════════════════════════════════════════════

@app.route("/")
def home():
    return render_template_string(HTML_DASHBOARD)


@app.route("/predict", methods=["POST"])
def predict():
    """
    Accepts all body measurements. Automatically selects the most accurate
    available formula based on what the user provided.

    Always calculated   : BMI, BMR, BF%, Lean Mass, TDEE, Macros
    With waist+neck     : US Navy BF%, Katch-McArdle BMR, WHR, WtHR
    With hip            : Full WHR, body shape classification
    With wrist          : Frame size (S/M/L), Hamwi ideal weight
    With shoulder       : Body shape classification (V-shape, Pear, etc.)
    """
    try:
        d      = request.get_json()
        age    = int(d["age"])
        gender = d["gender"]
        weight = float(d["weight"])
        height = float(d["height"])
        act    = d.get("activity_level", "moderate")
        goal   = d.get("fitness_goal", "maintain_weight")

        # Validate and clamp all inputs to safe ranges
        errors = []
        if not (15 <= age <= 80):
            errors.append(f"Age must be 15–80 (got {age})")
        if not (120 <= height <= 230):
            errors.append(f"Height must be 120–230 cm (got {height})")
        if not (30 <= weight <= 250):
            errors.append(f"Weight must be 30–250 kg (got {weight})")
        if errors:
            return jsonify({"success": False,
                            "message": " | ".join(errors)}), 400

        # Clamp to safe ranges after validation
        age    = max(15, min(age,    80))
        height = max(120, min(height, 230))
        weight = max(30,  min(weight, 250))

        # Optional measurements
        def opt(key): return float(d[key]) if d.get(key) else None
        waist_cm    = opt("waist_cm")
        neck_cm     = opt("neck_cm")
        hip_cm      = opt("hip_cm")
        wrist_cm    = opt("wrist_cm")
        shoulder_cm = opt("shoulder_cm")
        forearm_cm  = opt("forearm_cm")
        thigh_cm    = opt("thigh_cm")
        calf_cm     = opt("calf_cm")

        bmi = calculate_bmi(weight, height)

        # ── BF% and BMR — choose best available formula ───────────────────
        navy_result = None
        if waist_cm and neck_cm:
            navy_result = bf_navy(gender, height, waist_cm, neck_cm, hip_cm)

        if navy_result is not None:
            body_fat_pct = navy_result
            lean_mass_kg = round(weight * (1 - body_fat_pct / 100), 1)
            bmr          = bmr_katch_mcardle(lean_mass_kg)
            bf_formula   = "US Navy (±3–4%)"
            bmr_formula  = "Katch-McArdle (±5%)"
            mode         = "enhanced"
        else:
            body_fat_pct = bf_deurenberg(bmi, age, gender)
            lean_mass_kg = round(weight * (1 - body_fat_pct / 100), 1)
            bmr          = bmr_mifflin(age, gender, weight, height)
            bf_formula   = "Deurenberg (±3–5%)"
            bmr_formula  = "Mifflin-St Jeor (±10%)"
            mode         = "basic"

        fat_mass_kg = round(weight - lean_mass_kg, 1)
        tdee        = round(bmr * ACTIVITY_MULTIPLIERS.get(act, 1.55))
        daily       = round(tdee + GOAL_ADJUSTMENTS.get(goal, 0))
        macros      = calculate_macros(daily, lean_mass_kg, goal, body_fat_pct)

        # ── Extra indicators ──────────────────────────────────────────────
        result = {
            "success":           True,
            "mode":              mode,
            "bmr_formula":       bmr_formula,
            "bf_formula":        bf_formula,
            "bmi":               bmi,
            "bmi_category":      bmi_category(bmi),
            "bmr":               bmr,
            "tdee":              tdee,
            "daily_calories":    daily,
            "body_fat_pct":      body_fat_pct,
            "body_fat_category": body_fat_category(body_fat_pct, gender),
            "lean_mass_kg":      lean_mass_kg,
            "fat_mass_kg":       fat_mass_kg,
            "macros":            macros,
        }

        # WHR and WtHR (needs waist)
        if waist_cm:
            wthr = round(waist_cm / height, 3)
            if   wthr < 0.40: wthr_risk = "Underweight"
            elif wthr < 0.50: wthr_risk = "Healthy"
            elif wthr < 0.60: wthr_risk = "Overweight"
            else:             wthr_risk = "Obese"
            result["wthr"]      = wthr
            result["wthr_risk"] = wthr_risk

            if hip_cm:
                whr = round(waist_cm / hip_cm, 3)
                if gender == "male":
                    whr_risk = "Low" if whr < 0.90 else ("Moderate" if whr < 0.95 else "High")
                else:
                    whr_risk = "Low" if whr < 0.80 else ("Moderate" if whr < 0.85 else "High")
                result["whr"]      = whr
                result["whr_risk"] = whr_risk

        # Frame size and ideal weight (needs wrist)
        if wrist_cm:
            r = height / wrist_cm
            if gender == "male":
                frame = "Small" if r > 10.4 else ("Medium" if r > 9.6 else "Large")
            else:
                frame = "Small" if r > 11.0 else ("Medium" if r > 10.1 else "Large")
            result["frame_size"] = frame

            # Hamwi ideal weight
            inches_over_5ft = max(0, (height / 2.54) - 60)
            base  = 48.0 if gender == "male" else 45.5
            extra = 2.7  if gender == "male" else 2.2
            ideal = base + extra * inches_over_5ft
            if frame == "Small": ideal *= 0.90
            if frame == "Large": ideal *= 1.10
            result["ideal_weight_kg"] = round(ideal, 1)

        # Body shape (needs waist + hip or shoulder)
        if waist_cm and (hip_cm or shoulder_cm):
            hip_v   = hip_cm   or waist_cm * 1.1
            sho_v   = shoulder_cm or waist_cm * 1.3
            whr_v   = waist_cm / hip_v
            swr_v   = sho_v / waist_cm
            if gender == "male":
                if swr_v > 1.6 and whr_v < 0.85:  shape = "V-Shape (Athletic)"
                elif whr_v > 0.95:                  shape = "Apple (Android)"
                elif whr_v < 0.85:                  shape = "Rectangle"
                else:                               shape = "Oval"
            else:
                if whr_v < 0.75 and hip_v > sho_v: shape = "Pear (Gynoid)"
                elif whr_v > 0.85:                  shape = "Apple (Android)"
                elif abs(sho_v - hip_v) < 5:        shape = "Rectangle"
                else:                               shape = "Hourglass"
            result["body_shape"] = shape

        return jsonify(result)

    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/diseases/list", methods=["GET"])
def diseases_list():
    """Return all supported disease profiles for the UI."""
    try:
        return jsonify({"success": True, "diseases": get_all_diseases()})
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/meal-plan/generate", methods=["POST"])
def generate_meal_plan():
    """
    Generate a full-day personalised meal plan driven by body composition.

    Body:
        daily_calories   float   TDEE-adjusted target
        bmr              float   optional
        lean_mass_kg     float   optional — used to tune protein targets
        body_fat_pct     float   optional — used to adjust fat ratio
        goal             str
        disease_ids      list[str]
        seed             int     optional
    """
    try:
        if not MEAL_GEN_LOADED:
            return jsonify({"success": False,
                            "message": "Meal Plan Generator not ready"}), 503
        d             = request.get_json()
        cal           = float(d.get("daily_calories", 2000))
        bmr           = float(d.get("bmr", cal / 1.55))
        lean_mass_kg  = float(d.get("lean_mass_kg", 0))
        body_fat_pct  = float(d.get("body_fat_pct", 0))
        gender        = str(d.get("gender", "male"))
        goal          = d.get("goal", "maintain_weight")
        dis           = d.get("disease_ids", [])
        seed          = d.get("seed")
        followup_score = d.get("followup_score")

        plan = MEAL_GEN.generate(
            daily_calories=cal, bmr=bmr, goal=goal,
            disease_ids=dis,
            lean_mass_kg=lean_mass_kg if lean_mass_kg > 0 else None,
            body_fat_pct=body_fat_pct if body_fat_pct > 0 else None,
            gender=gender,
            followup_score=int(followup_score) if followup_score is not None else None,
            seed=int(seed) if seed is not None else None,
        )
        return jsonify({"success": True, **plan})
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/meals/swap", methods=["POST"])
def swap_meal():
    """
    Return slot-appropriate, disease-safe, row-492+ alternatives.

    Body (new fields):
        meal_name              str   food being replaced
        slot_type              str   breakfast|lunch|dinner|snack|any
        disease_ids            list
        target_calories        float calorie target for this food
        min_health_score       float
        current_meal_foods     list  all food names currently in this meal
        current_meal_totals    dict  {carbohydrates_g, sugars_g, sodium_mg,
                                      fats_g, protein_g, calories} of other
                                      foods in the meal EXCLUDING the one
                                      being swapped — used for cumulative check
        macro_target           dict  macros of the food being replaced
        disease_meal_thresholds dict {carbs, sugar, sodium, fats, calories}
                                      — per-meal limits from the active diseases
        top_n                  int

    Returns each alternative with:
        serving_g, serving_label, calories, protein_g, carbohydrates_g,
        fats_g, fiber_g, sugars_g, sodium_mg, health_score
      PLUS per-alternative projected new meal totals:
        new_meal_totals: {calories, carbohydrates_g, sugars_g, sodium_mg,
                          fats_g, protein_g}
        threshold_status: {nutrient: {safe, value, limit}} for each threshold
    """
    try:
        if not NUTRITION_LOADED:
            return jsonify({"success": False,
                            "message": "Nutrition data not loaded"}), 503

        d = request.get_json()
        meal_name           = d.get("meal_name",   "").strip()
        slot_type           = d.get("slot_type",   "any").lower()
        disease_ids         = d.get("disease_ids", [])
        target_cal          = float(d.get("target_calories", 0))
        top_n               = min(int(d.get("top_n", 10)), 20)
        body_fat_pct        = float(d.get("body_fat_pct", 0))
        gender              = d.get("gender", "male")
        goal                = d.get("goal", "maintain_weight")
        current_meal_foods  = [f.lower() for f in d.get("current_meal_foods", [])]
        macro_target        = d.get("macro_target", {})
        macro_prot          = float(macro_target.get("protein_g",       0))
        macro_carb          = float(macro_target.get("carbohydrates_g", 0))
        macro_fat           = float(macro_target.get("fats_g",          0))
        # Other foods' totals in this meal (excluding the one being swapped)
        other_totals        = d.get("current_meal_totals", {})
        # Disease per-meal limits sent from the client
        disease_thresholds  = d.get("disease_meal_thresholds", {})

        # ── Health score minimum ──────────────────────────────────────────────
        sent_min = d.get("min_health_score")
        if sent_min is not None:
            min_health_score = float(sent_min)
        else:
            min_health_score = 3.5  # global floor
            if "obesity" in disease_ids:
                min_health_score = 4.0
            elif body_fat_pct > 0:
                is_obese = body_fat_pct >= (25 if gender == "male" else 32)
                if goal == "lose_weight" or is_obese:
                    min_health_score = 4.0 if (goal == "lose_weight" and is_obese) else 3.5

        # ── Row-492 STRICT filter: only row-492+ everyday foods ──────────────
        # Use the generator's already-filtered meal pool directly.
        # MEALS_SUMMARY contains all 319 foods; we must restrict to 221.
        if MEAL_GEN_LOADED and hasattr(MEAL_GEN, "_priority_labels"):
            # Use the generator's filtered pool (already restricted to row-492+)
            df = MEAL_GEN.meals.copy()
        else:
            df = MEALS_SUMMARY.copy()
            # Fallback: filter by name
            if MEAL_GEN_LOADED and hasattr(MEAL_GEN, "_priority_labels"):
                df = df[df["name"].isin(MEAL_GEN._priority_labels)].copy()

        # ── Exclude current meal foods ────────────────────────────────────────
        excluded = {meal_name.lower()} | set(current_meal_foods)
        df = df[~df["name"].str.lower().isin(excluded)].copy()

        # ── Slot type filter ─────────────────────────────────────────────────
        SLOT_ALLOWED = {
            "breakfast":       {"breakfast"},
            "morning_snack":   {"snack"},
            "lunch":           {"lunch", "any"},
            "afternoon_snack": {"snack", "dessert"},
            "dinner":          {"dinner", "any"},
            "dessert":         {"dessert"},
            "any":             {"breakfast","lunch","dinner","snack","dessert","any"},
        }
        allowed_types = SLOT_ALLOWED.get(slot_type, {"any"})
        if "meal_type" in df.columns and slot_type != "any":
            slot_df = df[df["meal_type"].isin(allowed_types)]
            if len(slot_df) >= 5:
                df = slot_df

        # ── Health score filter ───────────────────────────────────────────────
        if min_health_score > 0 and "health_score" in df.columns:
            q = df[df["health_score"] >= min_health_score]
            if len(q) >= 5:
                df = q

        # ── Disease per-food filter (pool level) ─────────────────────────────
        if disease_ids:
            from disease_profiles import merge_profiles as _mp
            constraints = _mp(disease_ids)
            for key, val in constraints.get("thresholds", {}).items():
                col = key[4:] if key.startswith(("max_","min_")) else None
                if col and col in df.columns:
                    if key.startswith("max_"):
                        filtered = df[df[col] <= val * 1.5]  # loose pool filter
                    else:
                        filtered = df[df[col] >= val * 0.5]
                    if len(filtered) >= 5:
                        df = filtered
            if constraints.get("gluten_free", False):
                glow = {n.lower() for n in GLUTEN_MEALS}
                filtered = df[~df["name"].str.lower().isin(glow)]
                if len(filtered) >= 5:
                    df = filtered

        # ── True macro-matching: score by similarity at EXACT served grams ──────
        # For each candidate, calculate what grams it would need to match the
        # original's calories, then compare the resulting macros directly.
        # This gives genuine nutritional equivalence, not just calorie proximity.

        THRESH_FIELD = {
            "carbs":    "carbohydrates_g",
            "sugar":    "sugars_g",
            "sodium":   "sodium_mg",
            "fats":     "fats_g",
            "calories": "calories",
            "protein":  "protein_g",
        }
        OTHER_VALS = {
            "carbohydrates_g": float(other_totals.get("carbohydrates_g", 0)),
            "sugars_g":        float(other_totals.get("sugars_g",        0)),
            "sodium_mg":       float(other_totals.get("sodium_mg",       0)),
            "fats_g":          float(other_totals.get("fats_g",          0)),
            "calories":        float(other_totals.get("calories",        0)),
            "protein_g":       float(other_totals.get("protein_g",       0)),
        }

        # Pre-calculate exact served macros for each candidate
        scored = []
        for _, row in df.iterrows():
            name  = row["name"]
            p100  = MEAL_GEN._per100.get(name) if MEAL_GEN_LOADED else None
            r     = row.to_dict()

            # Always set display_name so Flutter can show the food name
            r["display_name"] = name.replace("_", " ").title()

            if p100 and p100["cal100"] > 0 and target_cal > 0:
                max_g   = MEAL_GEN._get_cap(name)
                # Grams needed to hit exact same calories as original food
                exact_g = target_cal / p100["cal100"] * 100
                # If exact_g > cap: this food can't match the calorie target at 200g
                # Serve at cap anyway — user can see the difference
                grams   = round(max(30, min(exact_g, max_g)) / 5) * 5
                f       = grams / 100

                r["serving_g"]        = grams
                r["serving_label"]    = MEAL_GEN._serving_label(name, grams)
                r["calories"]         = round(p100["cal100"]   * f, 1)
                r["protein_g"]        = round(p100["prot100"]  * f, 1)
                r["carbohydrates_g"]  = round(p100["carb100"]  * f, 1)
                r["fats_g"]           = round(p100["fat100"]   * f, 1)
                r["fiber_g"]          = round(p100["fiber100"] * f, 1)
                r["sugars_g"]         = round(p100["sugar100"] * f, 1)
                r["sodium_mg"]        = round(p100["sodium100"]* f, 1)

                # Calorie match: how close is this to the original's calories?
                calorie_match_pct = round(r["calories"] / max(target_cal, 1) * 100, 1)
                r["calorie_match_pct"] = calorie_match_pct
                r["cap_limited"] = (exact_g > max_g)  # True = can't fully match calories

                # Macro similarity score (lower = more similar)
                orig_cal  = max(target_cal, 1)
                orig_prot = max(macro_prot, 1)
                orig_carb = max(macro_carb, 1) if macro_carb > 0 else 1
                orig_fat  = max(macro_fat,  1) if macro_fat  > 0 else 1

                cal_diff  = abs(r["calories"]        - target_cal) / orig_cal
                prot_diff = abs(r["protein_g"]       - macro_prot) / orig_prot
                carb_diff = abs(r["carbohydrates_g"] - macro_carb) / orig_carb
                fat_diff  = abs(r["fats_g"]          - macro_fat)  / orig_fat

                # Weight: protein and calories count most
                macro_score = (cal_diff * 0.40 + prot_diff * 0.30
                               + carb_diff * 0.15 + fat_diff * 0.15)
                hs_bonus = float(row.get("health_score", 3.5)) * 0.02
                r["_match_score"] = round(macro_score - hs_bonus, 4)
            else:
                r["_match_score"] = 9999
                r["calorie_match_pct"] = 0
                r["cap_limited"] = False

            scored.append(r)

        # Sort by macro match score (ascending = best match first)
        scored.sort(key=lambda x: x["_match_score"])

        # ── Build results with disease safety check ───────────────────────────
        results = []
        for r in scored:
            if len(results) >= top_n:
                break

            # Cumulative disease safety check
            new_totals = {
                "carbohydrates_g": round(OTHER_VALS["carbohydrates_g"] + float(r.get("carbohydrates_g", 0)), 1),
                "sugars_g":        round(OTHER_VALS["sugars_g"]        + float(r.get("sugars_g",        0)), 1),
                "sodium_mg":       round(OTHER_VALS["sodium_mg"]       + float(r.get("sodium_mg",        0)), 1),
                "fats_g":          round(OTHER_VALS["fats_g"]          + float(r.get("fats_g",           0)), 1),
                "calories":        round(OTHER_VALS["calories"]        + float(r.get("calories",          0)), 1),
                "protein_g":       round(OTHER_VALS["protein_g"]       + float(r.get("protein_g",         0)), 1),
            }
            r["new_meal_totals"] = new_totals

            # Diff vs original food (so user sees exact nutritional impact)
            r["macro_diff"] = {
                "calories":        round(float(r.get("calories", 0))        - target_cal,  1),
                "protein_g":       round(float(r.get("protein_g", 0))       - macro_prot,  1),
                "carbohydrates_g": round(float(r.get("carbohydrates_g", 0)) - macro_carb,  1),
                "fats_g":          round(float(r.get("fats_g", 0))          - macro_fat,   1),
            }

            # Threshold check
            threshold_status = {}
            swap_safe = True
            for nutr_key, limit in disease_thresholds.items():
                field = THRESH_FIELD.get(nutr_key)
                if not field:
                    continue
                val  = new_totals.get(field, 0)
                safe = val <= float(limit) * 1.02
                if not safe:
                    swap_safe = False
                threshold_status[nutr_key] = {
                    "safe":  safe,
                    "value": round(val, 1),
                    "limit": float(limit),
                    "field": field,
                }
            r["threshold_status"] = threshold_status
            r["swap_safe"]        = swap_safe

            # Block unsafe swaps for disease users
            if disease_thresholds and not swap_safe:
                continue

            # Clean internal sort key
            r.pop("_match_score", None)
            results.append(r)

        return jsonify({
            "success":           True,
            "alternatives":      results,
            "slot_type":         slot_type,
            "min_health_score":  min_health_score,
            "other_meal_totals": OTHER_VALS,
        })

    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/meals/info", methods=["GET"])
def meal_info():
    """Return full macro info for one meal by name with exact grams."""
    try:
        if not NUTRITION_LOADED:
            return jsonify({"success": False,
                            "message": "Nutrition data not loaded"}), 503
        name       = request.args.get("name", "").strip()
        target_cal = float(request.args.get("target_calories", 0))

        match = MEALS_SUMMARY[MEALS_SUMMARY["name"].str.lower() == name.lower()]
        if match.empty:
            return jsonify({"success": False,
                            "message": f'Meal "{name}" not found'}), 404

        row = match.iloc[0]

        # Calculate exact grams
        grams        = None
        serving_label = None
        protein_g    = round(float(row.get("protein",       0)), 1)
        carb_g       = round(float(row.get("carbohydrates", 0)), 1)
        fat_g        = round(float(row.get("fats",          0)), 1)
        fiber_g      = round(float(row.get("fiber",         0)), 1)
        sugars_g     = round(float(row.get("sugars",        0)), 1)
        sodium_mg    = round(float(row.get("sodium",        0)), 1)
        calories     = round(float(row.get("calories",      0)), 1)

        if MEAL_GEN_LOADED and target_cal > 0:
            p100 = MEAL_GEN._per100.get(name)
            if p100 and p100["cal100"] > 0:
                max_g = MEAL_GEN._get_cap(name)
                grams   = round(max(30, min(target_cal / p100["cal100"] * 100, max_g)) / 5) * 5
                f       = grams / 100
                calories  = round(p100["cal100"]   * f, 1)
                protein_g = round(p100["prot100"]  * f, 1)
                carb_g    = round(p100["carb100"]  * f, 1)
                fat_g     = round(p100["fat100"]   * f, 1)
                fiber_g   = round(p100["fiber100"] * f, 1)
                sugars_g  = round(p100["sugar100"] * f, 1)
                sodium_mg = round(p100["sodium100"]* f, 1)
                serving_label = MEAL_GEN._serving_label(name, grams)

        food = {
            "name":            row["name"],
            "display_name":    row["name"].replace("_", " ").title(),
            "serving_g":       grams or round(float(row.get("calories", 0)) /
                               max(float(row.get("calorie_density", 100)), 1) * 100),
            "serving_label":   serving_label or f"{grams or 0}g",
            "calories":        calories,
            "protein_g":       protein_g,
            "carbohydrates_g": carb_g,
            "fats_g":          fat_g,
            "fiber_g":         fiber_g,
            "sugars_g":        sugars_g,
            "sodium_mg":       sodium_mg,
            "health_score":    round(float(row.get("health_score", 3.0)), 1),
            "meal_type":       row.get("meal_type", "any"),
        }
        return jsonify({"success": True, "food": food})
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/meals/list", methods=["GET"])
def list_meals():
    try:
        if not NUTRITION_LOADED:
            return jsonify({"success": False,
                            "message": "Nutrition data not loaded"}), 503
        return jsonify({
            "success": True,
            "total":   len(MEALS_SUMMARY),
            "meals":   MEALS_SUMMARY.to_dict("records"),
        })
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/meals/generate", methods=["POST"])
def generate_single_meal():
    try:
        if not NUTRITION_LOADED:
            return jsonify({"success": False,
                            "message": "Nutrition data not loaded"}), 503
        d          = request.get_json()
        target_cal = float(d.get("target_calories", 500))
        tolerance  = float(d.get("tolerance", 100))
        priority   = d.get("priority", "none")

        df    = MEALS_SUMMARY.copy()
        cands = df[abs(df["calories"] - target_cal) <= tolerance].copy()
        if cands.empty:
            cands = df.copy()

        if priority == "protein":
            cands["_s"] = -cands["protein"] * 0.6 + abs(cands["calories"] - target_cal) * 0.4
        elif priority == "low_carbs":
            cands["_s"] = cands["carbohydrates"] * 0.6 + abs(cands["calories"] - target_cal) * 0.4
        elif priority == "low_fat":
            cands["_s"] = cands["fats"] * 0.6 + abs(cands["calories"] - target_cal) * 0.4
        elif priority == "balanced":
            tot = (cands["protein"] + cands["carbohydrates"] + cands["fats"]).replace(0, 1)
            cands["_s"] = (
                abs(cands["protein"] / tot - 0.30)
                + abs(cands["carbohydrates"] / tot - 0.40)
                + abs(cands["fats"] / tot - 0.30)
                + abs(cands["calories"] - target_cal) * 0.01
            )
        else:
            cands["_s"] = abs(cands["calories"] - target_cal)

        cands = cands.sort_values("_s")
        best  = cands.iloc[0].to_dict()
        alts  = cands.iloc[1:5].to_dict("records")

        PLABELS = {
            "none": "Closest calorie match", "protein": "Highest protein",
            "low_carbs": "Lowest carbs", "low_fat": "Lowest fat",
            "balanced": "Balanced macros",
        }
        return jsonify({
            "success": True, "meal": best,
            "calorie_diff": round(best["calories"] - target_cal, 1),
            "match_info":   PLABELS.get(priority, "Best match"),
            "alternatives": alts,
        })
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


# ── Legacy endpoints ──────────────────────────────────────────────────────────


@app.route("/followup/analyze", methods=["POST"])
def followup_analyze():
    """
    End-of-day follow-up analysis.

    Body:
        sleep_hours      float   hours slept last night
        water_liters     float   total water consumed today
        stress_level     int     1–5
        physical_effort  int     1–5
        craving          str     "sugar" | "salt" | "none"
        daily_calories   float   total daily target (from /predict)
        calories_eaten   float   calories consumed so far today
    """
    try:
        d = request.get_json()

        sleep   = float(d.get("sleep_hours",     7))
        water   = float(d.get("water_liters",    2))
        stress  = int(d.get("stress_level",      1))
        effort  = int(d.get("physical_effort",   1))
        craving = str(d.get("craving", "none")).lower().strip()
        daily   = float(d.get("daily_calories",  2000))
        eaten   = float(d.get("calories_eaten",  0))

        # Logical limits: sleep 0–12h, water 0–5L
        sleep  = max(0.0,  min(sleep,  12.0))
        water  = max(0.0,  min(water,   5.0))
        stress = max(1,    min(stress,    5))
        effort = max(1,    min(effort,    5))
        daily  = max(800,  min(daily,  6000))
        eaten  = max(0,    min(eaten,  daily))
        if craving not in ("sugar", "salt", "none"):
            craving = "none"

        # Validate sleep > 12h — impossible
        if sleep > 12:
            return jsonify({"success": False,
                            "message": "Sleep cannot exceed 12 hours. Please enter a value between 0 and 12."}), 400

        # Use generator's filtered pool (row-492+) for recommendations
        # Pass MEAL_GEN so exact grams + serving labels are calculated
        meals_df = MEAL_GEN.meals if MEAL_GEN_LOADED else (
                   MEALS_SUMMARY if NUTRITION_LOADED else None)

        result = analyze_day(
            sleep_hours     = sleep,
            water_liters    = water,
            stress_level    = stress,
            physical_effort = effort,
            craving         = craving,
            daily_calories  = daily,
            calories_eaten  = eaten,
            meals_df        = meals_df,
            meal_gen        = MEAL_GEN if MEAL_GEN_LOADED else None,
        )
        return jsonify({"success": True, **result})

    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500

@app.route("/recommend/stats", methods=["GET"])
def recommendation_stats():
    try:
        if RECOMMENDATION_LOADED and recommendation_system:
            return jsonify({
                "success": True,
                "total_meals": len(recommendation_system["meals_df"]),
                "status": "available",
            })
        return jsonify({"success": False, "message": "Model not loaded"}), 503
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


@app.route("/recommend/similar", methods=["POST"])
def recommend_similar_meals():
    try:
        if not RECOMMENDATION_LOADED:
            return jsonify({"success": False, "message": "System not loaded"}), 503
        d         = request.get_json()
        meal_name = d.get("meal_name")
        top_n     = d.get("top_n", 5)
        with open("models/meal_index.json", "r") as f:
            meal_index = json.load(f)
        if meal_name not in meal_index:
            return jsonify({"success": False,
                            "message": f'Meal "{meal_name}" not found'}), 404
        idx  = meal_index[meal_name]
        sims = recommendation_system["similarity_matrix"][idx]
        top  = sims.argsort()[::-1][1:top_n + 1]
        recs = [{"name": recommendation_system["meals_df"][i]["name"],
                 "score": float(sims[i])} for i in top]
        return jsonify({"success": True, "query_meal": meal_name,
                        "recommendations": recs})
    except Exception as e:
        return jsonify({"success": False, "message": str(e)}), 500


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000, debug=True)