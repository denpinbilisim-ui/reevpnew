#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Çark ödülü stok + teslimat bilgisi migration'ı:
- wheel_prize: stock, required_info kolonları
- wheel_spin: delivery_info, delivery_status kolonları

.env'deki DATABASE_URL hangi veritabanını gösteriyorsa (PostgreSQL veya SQLite) onda çalışır.
"""

from sqlalchemy import inspect, text

from app import app, db

COLUMNS = {
    'wheel_prize': {
        'stock': 'INTEGER',
        'required_info': 'VARCHAR(100)',
    },
    'wheel_spin': {
        'delivery_info': 'TEXT',
        'delivery_status': 'VARCHAR(20)',
    },
}

if __name__ == '__main__':
    with app.app_context():
        insp = inspect(db.engine)
        with db.engine.begin() as conn:
            for table, cols in COLUMNS.items():
                existing = {c['name'] for c in insp.get_columns(table)}
                for col, coltype in cols.items():
                    if col in existing:
                        print(f'{table}.{col} zaten mevcut')
                    else:
                        conn.execute(text(f'ALTER TABLE {table} ADD COLUMN {col} {coltype}'))
                        print(f'{table}.{col} eklendi')
    print('Migration tamamlandi!')
