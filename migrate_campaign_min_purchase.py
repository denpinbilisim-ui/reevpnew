#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Kampanya minimum alışveriş tutarı migration'ı:
- campaign tablosuna min_purchase_amount kolonu ekler

.env'deki DATABASE_URL hangi veritabanını gösteriyorsa (PostgreSQL veya SQLite) onda çalışır.
"""

from sqlalchemy import inspect, text

from app import app, db

if __name__ == '__main__':
    with app.app_context():
        columns = [c['name'] for c in inspect(db.engine).get_columns('campaign')]
        if 'min_purchase_amount' in columns:
            print('campaign.min_purchase_amount zaten mevcut')
        else:
            with db.engine.begin() as conn:
                conn.execute(text('ALTER TABLE campaign ADD COLUMN min_purchase_amount FLOAT'))
            print('campaign.min_purchase_amount eklendi')
    print('Migration tamamlandi!')
