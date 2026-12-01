#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""campaign_usage.receipt_no kolonu migration'ı.

.env'deki DATABASE_URL hangi veritabanını gösteriyorsa (PostgreSQL veya SQLite) onda çalışır.
"""

from sqlalchemy import inspect, text

from app import app, db

if __name__ == '__main__':
    with app.app_context():
        insp = inspect(db.engine)
        existing = {c['name'] for c in insp.get_columns('campaign_usage')}
        if 'receipt_no' in existing:
            print('campaign_usage.receipt_no zaten mevcut')
        else:
            with db.engine.begin() as conn:
                conn.execute(text('ALTER TABLE campaign_usage ADD COLUMN receipt_no VARCHAR(100)'))
            print('campaign_usage.receipt_no eklendi')
    print('Migration tamamlandi!')
