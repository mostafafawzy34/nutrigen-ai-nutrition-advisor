import pandas as pd
import numpy as np
from sklearn.neighbors import NearestNeighbors
import os

# 1. Load your Cleaned Data
current_folder = os.path.dirname(os.path.abspath(__file__))
file_path = os.path.join(current_folder, 'cleaned_food_data.csv')

if not os.path.exists(file_path):
    print(f"Error: Could not find {file_path}. Please run preprocess_data.py first.")
    exit()

df = pd.read_csv(file_path)

# --- AUTO-DETECT COLUMNS ---
col_map = {col.lower(): col for col in df.columns}
p_col = col_map.get('protein')
f_col = col_map.get('fats') or col_map.get('fat')
c_col = col_map.get('carbs') or col_map.get('carbohydrate')
cal_col = col_map.get('calories') or col_map.get('energy') or col_map.get('kcal')

# Safety check: see what columns actually exist
if not all([p_col, f_col, c_col, cal_col]):
    print(f"Error: Missing columns. Found in file: {list(df.columns)}")
    exit()

# 2. Setup the KNN Model using the detected columns
features = df[[p_col, f_col, c_col, cal_col]]
model = NearestNeighbors(n_neighbors=5, algorithm='ball_tree')
model.fit(features)

def get_recommendations(target_calories, target_protein, target_fats, target_carbs):
    # Match the order: Protein, Fats, Carbs, Calories
    query = np.array([[target_protein, target_fats, target_carbs, target_calories]])
    
    distances, indices = model.kneighbors(query)
    
    print(f"\n--- Top Recommended Meals for Your Target ---")
    for i in indices[0]:
        meal = df.iloc[i]
        print(f"-> {meal['food_name']}")
        print(f"   (Cals: {meal[cal_col]}, P: {meal[p_col]}g, F: {meal[f_col]}g, C: {meal[c_col]}g)\n")

# --- TEST IT ---
get_recommendations(target_calories=500, target_protein=25, target_fats=27, target_carbs=37)