#!/usr/bin/env python3
"""
Database migration script to add reev_pasta_api_key column to branch table
"""

import sqlite3
import os
from datetime import datetime

def migrate():
    """Add reev_pasta_api_key column to branch table if it doesn't exist"""

    # Flask hem kok dizindeki hem de instance/ klasorundeki DB'yi kullanabilir
    db_paths = [
        os.path.join(os.path.dirname(__file__), 'cafe_loyalty.db'),
        os.path.join(os.path.dirname(__file__), 'instance', 'cafe_loyalty.db'),
    ]

    overall_success = True

    for db_path in db_paths:
        if not os.path.exists(db_path):
            print(f"Database file not found (skipped): {db_path}")
            continue

        print(f"\nProcessing: {db_path}")
        conn = None
        try:
            conn = sqlite3.connect(db_path)
            cursor = conn.cursor()

            cursor.execute("PRAGMA table_info(branch)")
            columns = [column[1] for column in cursor.fetchall()]

            if 'reev_pasta_api_key' not in columns:
                print("  Adding reev_pasta_api_key column to branch table...")
                cursor.execute("ALTER TABLE branch ADD COLUMN reev_pasta_api_key VARCHAR(200)")
                conn.commit()
                print("  [OK] reev_pasta_api_key column added successfully")
            else:
                print("  [OK] reev_pasta_api_key column already exists")

        except sqlite3.Error as e:
            print(f"  [ERROR] Database error: {e}")
            overall_success = False
        except Exception as e:
            print(f"  [ERROR] Unexpected error: {e}")
            overall_success = False
        finally:
            if conn:
                conn.close()

    return overall_success

if __name__ == "__main__":
    print("=" * 50)
    print("ReevPasta API Key Migration Script")
    print("=" * 50)
    print(f"Starting migration at {datetime.now()}")
    print()

    success = migrate()

    print()
    if success:
        print("[OK] Migration completed successfully!")
    else:
        print("[ERROR] Migration failed!")

    print("=" * 50)
