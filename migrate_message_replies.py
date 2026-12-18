#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""message.replied_to_id kolonu (admin destek cevaplarinin hangi talebe ait oldugunu tutar).

.env'deki DATABASE_URL hangi veritabanini gosteriyorsa (PostgreSQL veya SQLite) onda calisir.
"""

from sqlalchemy import inspect, text

from app import app, db

if __name__ == '__main__':
    with app.app_context():
        inspector = inspect(db.engine)
        existing = {c['name'] for c in inspector.get_columns('message')}
        if 'replied_to_id' in existing:
            print('message.replied_to_id zaten var')
        else:
            with db.engine.begin() as conn:
                conn.execute(text(
                    'ALTER TABLE message ADD COLUMN replied_to_id INTEGER '
                    'REFERENCES message(id)'))
            print('message.replied_to_id eklendi')
    print('Migration tamamlandi!')
