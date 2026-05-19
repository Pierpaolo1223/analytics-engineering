import os
import glob
import pandas as pd
from sqlalchemy import create_engine

# Connessione al database PostgreSQL locale di Docker
DATABASE_URL = "postgresql://ae_interview:password@db:5432/analytics_db"
engine = create_engine(DATABASE_URL)

def ingest_companies():
    print("⏳ Loading company information...")
    company_files = glob.glob("input/country_and_industry/*.csv")
    if not company_files:
        print("❌ No file fount in input/country_and_industry/")
        return
    
    df = pd.concat([pd.read_csv(f) for f in company_files], ignore_index=True)
    
    # --- AGGIUNGI QUESTA RIGA PER TRASFORMARE LE COLONNE IN MINUSCOLO ---
    df.columns = df.columns.str.lower()
    
    df.to_sql("raw_companies", engine, if_exists="replace", index=False)
    print(f"✅ 'raw_companies' table created with {len(df)} righe.")

def ingest_events():
    print("⏳ Loading event data...")
    csv_files = glob.glob("input/events/**/*.csv", recursive=True)
    parquet_files = glob.glob("input/events/**/*.parquet", recursive=True)
    
    all_dfs = []
    for file in csv_files:
        all_dfs.append(pd.read_csv(file))
    for file in parquet_files:
        all_dfs.append(pd.read_parquet(file))
        
    if not all_dfs:
        print("❌ No events file fount.")
        return
        
    df_events = pd.concat(all_dfs, ignore_index=True)
    
    # --- AGGIUNGI QUESTA RIGA PER TRASFORMARE LE COLONNE IN MINUSCOLO ---
    df_events.columns = df_events.columns.str.lower()
    
    if 'timestamp' in df_events.columns:
        df_events['timestamp'] = pd.to_datetime(df_events['timestamp'])
    
    df_events.to_sql("raw_events", engine, if_exists="replace", index=False)
    print(f"✅ Tabella 'raw_events' creata con {len(df_events)} righe totali.")


if __name__ == "__main__":
    # Forziamo la creazione dello schema 'main' prima dell'ingestion
    import glob
    print("Company files found:", glob.glob("input/country_and_industry/*.csv"))
    print("Event files found:", glob.glob("input/events/**/*.csv", recursive=True))

    from sqlalchemy import text
    with engine.connect() as conn:
        conn.execute(text("CREATE SCHEMA IF NOT EXISTS main;"))
        conn.commit()
        print("✅ 'main' schema verificated/created.")
        
    ingest_companies()
    ingest_events()
    print("🎉 Ingestion completed successfull inside the DB!")

