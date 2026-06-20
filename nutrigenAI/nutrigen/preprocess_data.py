import pandas as pd
import numpy as np
from sklearn.preprocessing import LabelEncoder, StandardScaler
import os

# ======================
# Configuration
# ======================
# Linked directly to your specific file names in the same folder
INPUT_FILE = 'nutrition.csv'  
OUTPUT_FILE = 'processed_meals.csv'

def load_dataset(filepath):
    print(f"📂 Loading dataset from {filepath}...")
    try:
        # We use low_memory=False to avoid DtypeWarnings
        df = pd.read_csv(filepath, low_memory=False)
        print(f"✅ Loaded {len(df)} rows")
        return df
    except FileNotFoundError:
        print(f"❌ Error: {filepath} not found.")
        print(f"   Make sure {filepath} is in: {os.getcwd()}")
        return None

def clean_dataset(df):
    print("\n🧹 Cleaning dataset...")
    # Remove exact duplicates
    df = df.drop_duplicates()
    
    # Fill missing numbers with 0 so the AI doesn't crash
    numerical_cols = df.select_dtypes(include=[np.number]).columns
    df[numerical_cols] = df[numerical_cols].fillna(0)
    
    # Fill missing text with 'Unknown'
    categorical_cols = df.select_dtypes(include=['object']).columns
    for col in categorical_cols:
        df[col] = df[col].fillna('Unknown')
        
    return df

def engineer_nutrition_features(df):
    print("\n🔧 Engineering features...")
    # Using 'weight' from your nutrition.csv to calculate density
    if 'calories' in df.columns and 'weight' in df.columns:
        # Avoid division by zero
        df['calorie_density'] = df['calories'] / (df['weight'].replace(0, 1) / 100)
    
    # Standardize column name for the next module
    if 'carbohydrates' in df.columns:
        df['carbs'] = df['carbohydrates']
    
    return df

def encode_categorical_variables(df):
    print("\n🔢 Encoding categorical variables...")
    if 'label' in df.columns:
        le = LabelEncoder()
        df['label_encoded'] = le.fit_transform(df['label'].astype(str))
        print(f"   Encoded {len(le.classes_)} unique food labels")
    return df

def save_processed_data(df, filepath):
    print(f"\n💾 Saving processed data to {filepath}...")
    
    # FIX: This handles the Windows "Empty Path" error
    directory = os.path.dirname(filepath)
    if directory and directory != "":
        os.makedirs(directory, exist_ok=True)
        
    df.to_csv(filepath, index=False)
    print(f"✅ SUCCESS! File saved as: {filepath}")

def main():
    print("=" * 50)
    print("NUTRIGEN AI - DATA PREPROCESSING")
    print("=" * 50)
    
    # 1. Load
    df = load_dataset(INPUT_FILE)
    
    if df is not None:
        # 2. Clean
        df = clean_dataset(df)
        
        # 3. Features
        df = engineer_nutrition_features(df)
        
        # 4. Encode
        df = encode_categorical_variables(df)
        
        # 5. Save
        save_processed_data(df, OUTPUT_FILE)
        print("=" * 50)
        print("Next: Use 'processed_meals.csv' in your AI model.")

if __name__ == '__main__':
    main()