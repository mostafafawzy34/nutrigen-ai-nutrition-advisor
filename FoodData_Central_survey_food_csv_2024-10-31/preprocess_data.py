import pandas as pd
import os

current_folder = os.path.dirname(os.path.abspath(__file__))
food_path = os.path.join(current_folder, 'food.csv')
nut_val_path = os.path.join(current_folder, 'food_nutrient.csv')

print("--- FINAL DATA RECOVERY ---")

food = pd.read_csv(food_path)
nut_vals = pd.read_csv(nut_val_path)

# 1. Get the most common nutrient IDs in this file (usually Protein, Fat, Carbs, Energy)
top_nutrients = nut_vals['nutrient_id'].value_counts().head(4).index.tolist()
print(f"Detected Nutrient IDs: {top_nutrients}")

# 2. Filter for these top 4
nut_vals = nut_vals[nut_vals['nutrient_id'].isin(top_nutrients)]

# 3. Pivot
nutrient_pivot = nut_vals.pivot_table(
    index='fdc_id', 
    columns='nutrient_id', 
    values='amount'
).reset_index()

# 4. Merge
final_df = pd.merge(food[['fdc_id', 'description']], nutrient_pivot, on='fdc_id', how='inner')

# 5. POSITION-BASED RENAMING
# Usually the order in FNDDS is: [fdc_id, description, Protein, Fat, Carbs, Energy]
# We look at the actual count of columns and map them
if len(final_df.columns) >= 6:
    cols = list(final_df.columns)
    # Keeping fdc_id and description, then naming the rest
    new_names = [cols[0], 'food_name', 'protein', 'fats', 'carbs', 'calories']
    final_df.columns = new_names
else:
    print(f"Error: Only found {len(final_df.columns)} columns. Try re-downloading food_nutrient.csv")

# 6. Save
output_path = os.path.join(current_folder, 'cleaned_food_data.csv')
final_df.dropna(inplace=True)
final_df.to_csv(output_path, index=False)

print(f"DONE! Verified Columns: {list(final_df.columns)}")