#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""shop_order tablosuna yeni teslimat/iletisim kolonlari ekler:
- contact_email  VARCHAR(120)
- tc_kimlik_no   VARCHAR(11)
- neighborhood   VARCHAR(100)

.env'deki DATABASE_URL hangi veritabanini gosteriyorsa (PostgreSQL veya SQLite) onda calisir.
"""

from sqlalchemy import inspect, text

from app import app, db

COLUMNS = [
    ('contact_email', 'VARCHAR(120)'),
    ('tc_kimlik_no', 'VARCHAR(11)'),
    ('neighborhood', 'VARCHAR(100)'),
]

if __name__ == '__main__':
    with app.app_context():
        inspector = inspect(db.engine)
        dialect = db.engine.dialect.name
        existing = {c['name'] for c in inspector.get_columns('shop_order')}
        for col_name, col_type in COLUMNS:
            if col_name in existing:
                print(f'shop_order.{col_name} zaten var')
                continue
            with db.engine.begin() as conn:
                conn.execute(text(f'ALTER TABLE shop_order ADD COLUMN {col_name} {col_type}'))
            print(f'shop_order.{col_name} eklendi ({col_type})')
    print('Migration tamamlandi!')
