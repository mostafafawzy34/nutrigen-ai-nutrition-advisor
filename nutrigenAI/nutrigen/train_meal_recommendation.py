import numpy as np
import pandas as pd
import json
import joblib
import os
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.preprocessing import StandardScaler

# ======================
# Configuration
# ======================
OUTPUT_DIR = 'models'
MEALS_PATH = 'processed_meals.csv' 

os.makedirs(OUTPUT_DIR, exist_ok=True)

print("=" * 60)
print("NUTRIGUIDE AI - MEAL RECOMMENDATION SYSTEM")
print("=" * 60)

# ======================
# 1. Load and Fix Data
# ======================
print("\n[1/6] Loading and cleaning dataset...")

try:
    # Read the CSV
    meals_df = pd.read_csv(MEALS_PATH)
    
    # CRITICAL FIX: Remove duplicate column names immediately
    # If there are two 'calories' columns, this keeps only the first one
    meals_df = meals_df.loc[:, ~meals_df.columns.duplicated()]
    
    # Standardize column headers (lowercase and no spaces)
    meals_df.columns = [c.strip().lower() for c in meals_df.columns]
    
    # Map common variations to our expected names
    name_map = {
        'meal': 'name', 'recipe': 'name', 'food': 'name', 
        'title': 'name', 'carbs': 'carbohydrates', 'fat': 'fats'
    }
    meals_df = meals_df.rename(columns=name_map)
    
    # Ensure 'name' exists
    if 'name' not in meals_df.columns:
        print("⚠️ Warning: No name column found. Using the first column.")
        meals_df['name'] = meals_df.iloc[:, 0]

    print(f"✓ Loaded {len(meals_df)} meals.")
except Exception as e:
    print(f"✗ Error loading CSV: {e}")
    exit(1)

# ======================
# 2. Feature Engineering
# ======================
print("\n[2/6] Engineering nutritional features...")

target_cols = ['calories', 'protein', 'carbohydrates', 'fats']

for col in target_cols:
    if col in meals_df.columns:
        # Extra safety check: if col_data is still somehow a DataFrame, pick first column
        col_data = meals_df[col]
        if hasattr(col_data, 'ndim') and col_data.ndim > 1:
            col_data = col_data.iloc[:, 0]
        
        # Convert to numeric, replace text/errors with 0
        meals_df[col] = pd.to_numeric(col_data, errors='coerce').fillna(0)
    else:
        print(f"⚠️ Column '{col}' not found. Defaulting to 0.")
        meals_df[col] = 0.0

# Calculate specific nutritional ratios
meals_df['protein_ratio'] = (meals_df['protein'] * 4) / meals_df['calories'].replace(0, 1)
meals_df['fat_ratio'] = (meals_df['fats'] * 9) / meals_df['calories'].replace(0, 1)

# Prepare text features for similarity search
meals_df['text_features'] = (
    meals_df['name'].astype(str).fillna('') + ' ' +
    meals_df.get('category', pd.Series(['']*len(meals_df))).fillna('').astype(str) + ' ' +
    meals_df.get('cuisine', pd.Series(['']*len(meals_df))).fillna('').astype(str)
)

# ======================
# 3. Build AI Model Components
# ======================
print("\n[3/6] Building TF-IDF and Scaling features...")

# Text similarity logic
tfidf = TfidfVectorizer(max_features=100, stop_words='english')
tfidf_matrix = tfidf.fit_transform(meals_df['text_features'])

# Nutritional similarity logic
nutri_data = meals_df[['calories', 'protein', 'carbohydrates', 'fats', 'protein_ratio', 'fat_ratio']]
scaler = StandardScaler()
nutri_scaled = scaler.fit_transform(nutri_data)

# ======================
# 4. Final Recommendation Logic
# ======================
print("\n[4/6] Computing Similarity Matrix...")

# Stack text and nutrition scores together (50/50 weighting)
combined = np.hstack([
    tfidf_matrix.toarray() * 0.5,
    nutri_scaled * 0.5
])

sim_matrix = cosine_similarity(combined)

# ======================
# 5. Exporting "Brain" Files
# ======================
print("\n[5/6] Saving system to 'models/'...")

# Save the main PKL file
joblib.dump({
    'similarity_matrix': sim_matrix,
    'tfidf_vectorizer': tfidf,
    'scaler_nutrition': scaler,
    'meals_df': meals_df[['name', 'calories', 'protein', 'carbohydrates', 'fats']].to_dict('records')
}, os.path.join(OUTPUT_DIR, 'meal_recommendation_system.pkl'))

# Save the index for quick searches
meal_idx = {str(row['name']): i for i, row in enumerate(meals_df.to_dict('records'))}
with open(os.path.join(OUTPUT_DIR, 'meal_index.json'), 'w') as f:
    json.dump(meal_idx, f, indent=2)

print("\n" + "=" * 60)
print("✅ SYSTEM READY: Run 'python app.py' to start!")
print("=" * 60)