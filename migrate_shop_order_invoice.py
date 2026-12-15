#!/usr/bin/env python3
"""ShopOrder tablosuna fatura bilgileri kolonlarını ekler."""
import sqlite3
import os
from datetime import datetime

def migrate_database():
    db_path = 'instance/test_shop.db'
    
    if not os.path.exists(db_path):
        print("Database file not found. Will be created when app starts.")
        return
    
    try:
        conn = sqlite3.connect(db_path)
        cursor = conn.cursor()
        
        # Check if columns exist in shop_order table
        cursor.execute("PRAGMA table_info(shop_order)")
        columns = [column[1] for column in cursor.fetchall()]
        
        columns_to_add = [
            ('wants_invoice', 'BOOLEAN DEFAULT 0'),
            ('invoice_company_name', 'VARCHAR(200)'),
            ('invoice_tax_office', 'VARCHAR(100)'),
            ('invoice_tax_number', 'VARCHAR(50)'),
            ('invoice_tax_id', 'VARCHAR(50)')
        ]
        
        for col_name, col_type in columns_to_add:
            if col_name not in columns:
                print(f"Adding {col_name} column to shop_order table...")
                cursor.execute(f"ALTER TABLE shop_order ADD COLUMN {col_name} {col_type}")
                print(f"{col_name} column added successfully!")
            else:
                print(f"{col_name} column already exists.")
        
        conn.commit()
        conn.close()
        
    except Exception as e:
        print(f"Migration error: {e}")

if __name__ == "__main__":
    migrate_database()
