import pandas as pd
import uuid
from datetime import datetime

# File paths
INPUT_FILE = '/Users/shreyasjadhav/Documents/KrishnaApp/excel/Merged file-3.xlsx'
OUTPUT_FILE = '/Users/shreyasjadhav/Documents/KrishnaApp/voter-connect-pro/voters_import.csv'

def prepare_csv():
    print(f"Reading {INPUT_FILE}...")
    try:
        df = pd.read_excel(INPUT_FILE)
    except Exception as e:
        print(f"Error reading Excel file: {e}")
        return

    # Map Excel columns to Database columns
    column_mapping = {
        'Serial No': 'slnoinpart',
        'EPIC No': 'epic_number',
        'Candidate Name': 'applicant_full_name',
        'Candidate Name_Eng': 'applicant_full_name_l1',
        'Relation Name': 'relation_full_name',
        'Relation Name_Eng': 'relation_full_name_l1',
        'Relation Type': 'relation_type',
        'House No': 'house_number',
        'Age': 'age',
        'Gender': 'gender',
        'Address': 'v_address',
        'AC No': 'ac_no',
        'Part No': 'part_no',
        'New Sr No': 'new_sr_no'
    }

    # Rename columns
    print("Renaming columns...")
    df = df.rename(columns=column_mapping)

    # Select only the columns that exist in the mapping
    # (This avoids errors if the Excel has extra columns we don't need, 
    # but we should ensure all mapped columns exist)
    available_columns = [c for c in column_mapping.values() if c in df.columns]
    
    # Check for missing required columns
    missing_columns = set(column_mapping.values()) - set(df.columns)
    if missing_columns:
        print(f"Warning: The following mapped columns were not found in the Excel: {missing_columns}")
        # We can proceed, but these columns will be missing from the CSV (or we can add them as empty)
        for col in missing_columns:
            df[col] = None
            available_columns.append(col)

    df = df[available_columns]

    # Add system columns
    print("Adding system columns...")
    # Generate UUIDs? Supabase can generate them if we omit the ID column on import, 
    # OR we can generate them here. 
    # If we want to import via Supabase dashboard CSV import, it's often safer to let Supabase handle IDs 
    # unless we need to reference them immediately.
    # However, the user asked to "import the new excel in database".
    # Let's add 'created_at' and 'updated_at' for completeness, though Supabase defaults handle this.
    # We will NOT add 'id' so Supabase generates it.
    
    # Ensure 'age' is numeric, handle non-numeric gracefully
    df['age'] = pd.to_numeric(df['age'], errors='coerce')
    # Cast to Int64 (nullable integer) to remove decimals like .0
    df['age'] = df['age'].astype('Int64')

    # Export to CSV
    print(f"Exporting to {OUTPUT_FILE}...")
    df.to_csv(OUTPUT_FILE, index=False)
    print("Done!")

if __name__ == "__main__":
    prepare_csv()
