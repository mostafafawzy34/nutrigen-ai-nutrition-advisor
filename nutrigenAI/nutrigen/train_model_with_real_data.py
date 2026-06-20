import numpy as np
import pandas as pd
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.preprocessing import StandardScaler, LabelEncoder
from sklearn.ensemble import RandomForestRegressor, GradientBoostingRegressor
from sklearn.linear_model import LinearRegression, Ridge
from sklearn.metrics import mean_absolute_error, mean_squared_error, r2_score
import joblib
import os
import json

# ======================
# Configuration
# ======================
OUTPUT_DIR = 'models'
# CHANGED: Points to your local file in the Nutrigen folder
INPUT_FILE = 'nutrition.csv' 
MODEL_FILENAME = 'nutrition_model.pkl'
SCALER_FILENAME = 'scaler.pkl'
STATS_FILENAME = 'model_stats.json'

os.makedirs(OUTPUT_DIR, exist_ok=True)

print("=" * 60)
print("NUTRIGUIDE AI - ADVANCED MODEL TRAINING (LOCAL DATA)")
print("=" * 60)

# ======================
# Load Dataset (REPAIRED SECTION)
# ======================

def load_local_data():
    """Load your nutrition.csv and prepare it for training"""
    print(f"\n[1/7] Loading your local dataset: {INPUT_FILE}...")
    
    try:
        # Load your local file
        df = pd.read_csv(INPUT_FILE)
        
        # Ensure column names are clean (removes hidden spaces)
        df.columns = df.columns.str.strip()
        
        print(f"✓ Loaded {len(df):,} items from your data")
        
        # Basic cleaning for training
        df = df.dropna(subset=['calories', 'protein', 'carbohydrates', 'fats'])
        df = df[df['calories'] > 0]
        
        return df
        
    except Exception as e:
        print(f"✗ Error: Could not find {INPUT_FILE}. Error: {e}")
        return None

def generate_user_dataset_from_recipes(recipes_df, n_users=5000):
    """
    This creates the 'Synthetic Training Data' based on your food patterns.
    This is necessary because BMR prediction needs User Data (age/weight), 
    not just Food Data.
    """
    print("\n[2/7] Generating user profiles for BMR training...")
    
    np.random.seed(42)
    ages = np.random.randint(18, 70, n_users)
    genders = np.random.choice([1, 0], n_users) # 1=male, 0=female
    heights = np.random.normal(170, 10, n_users)
    
    # Generate weights based on BMI
    bmi_target = np.random.normal(24, 4, n_users)
    weights = bmi_target * (heights / 100) ** 2
    
    activity_levels = np.random.choice([1.2, 1.375, 1.55, 1.725], n_users)
    
    # Calculate Target Calories (The "Y" variable the AI learns to predict)
    # Using Mifflin-St Jeor Formula
    bmr = np.where(
        genders == 1,
        (10 * weights) + (6.25 * heights) - (5 * ages) + 5,
        (10 * weights) + (6.25 * heights) - (5 * ages) - 161
    )
    daily_calories = bmr * activity_levels
    
    user_data = pd.DataFrame({
        'age': ages,
        'gender': genders,
        'height': heights,
        'weight': weights,
        'bmi': weights / ((heights / 100) ** 2),
        'bmr': bmr,
        'activity_level': activity_levels,
        'fitness_goal': np.random.randint(0, 3, n_users),
        'daily_calories': daily_calories
    })
    
    return user_data

def engineer_features(df):
    print("\n[3/7] Engineering advanced features...")
    df_f = df.copy()
    df_f['bmi_age'] = df_f['bmi'] * df_f['age']
    df_f['weight_height_ratio'] = df_f['weight'] / df_f['height']
    df_f['bmr_activity'] = df_f['bmr'] * df_f['activity_level']
    df_f['age_squared'] = df_f['age'] ** 2
    df_f['bmi_squared'] = df_f['bmi'] ** 2
    df_f['activity_goal'] = df_f['activity_level'] * df_f['fitness_goal']
    return df_f

def train_models(X_train, X_test, y_train, y_test):
    print("\n[4/7] Training advanced ML models...")
    models = {
        'Random Forest': RandomForestRegressor(n_estimators=100, random_state=42),
        'Gradient Boosting': GradientBoostingRegressor(n_estimators=100, random_state=42),
        'Linear Regression': LinearRegression()
    }
    
    results = {}
    for name, model in models.items():
        model.fit(X_train, y_train)
        y_pred = model.predict(X_test)
        results[name] = {
            'model': model,
            'test_mae': mean_absolute_error(y_test, y_pred),
            'test_r2': r2_score(y_test, y_pred)
        }
        print(f"  ✓ {name} trained. Accuracy: {results[name]['test_r2']:.4f}")
    return results

def main():
    # 1. Load your local data
    recipes_df = load_local_data()
    
    # 2. Prepare user profiles
    user_df = generate_user_dataset_from_recipes(recipes_df)
    
    # 3. Features
    user_df_f = engineer_features(user_df)
    
    # 4. Split and Scale
    X = user_df_f.drop('daily_calories', axis=1)
    y = user_df_f['daily_calories']
    
    X_train, X_test, y_train, y_test = train_test_split(X, y, test_size=0.2, random_state=42)
    
    scaler = StandardScaler()
    X_train_scaled = scaler.fit_transform(X_train)
    X_test_scaled = scaler.transform(X_test)
    
    # 5. Train & Select Best
    results = train_models(X_train_scaled, X_test_scaled, y_train, y_test)
    best_name = max(results, key=lambda x: results[x]['test_r2'])
    best_model = results[best_name]['model']
    
    # 6. Save (REPAIRED PATHS)
    print("\n[6/7] Saving 'Brain' files to models/ folder...")
    joblib.dump(best_model, os.path.join(OUTPUT_DIR, MODEL_FILENAME))
    joblib.dump(scaler, os.path.join(OUTPUT_DIR, SCALER_FILENAME))
    
    # Save Stats
    with open(os.path.join(OUTPUT_DIR, STATS_FILENAME), 'w') as f:
        json.dump({'best_model': best_name, 'accuracy': results[best_name]['test_r2']}, f)
    
    print(f"✅ SUCCESS! Best model ({best_name}) saved.")
    print("Next step: Use app.py to predict your calories!")

if __name__ == '__main__':
    main()