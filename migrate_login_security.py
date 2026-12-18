#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Login guvenlik kolonlari:
- user: failed_login_attempts, login_locked_until

.env'deki DATABASE_URL hangi veritabanini gosteriyorsa (PostgreSQL veya SQLite) onda calisir.
"""

from sqlalchemy import inspect, text

from app import app, db

COLUMNS = [
    ('failed_login_attempts', 'INTEGER DEFAULT 0'),
    ('login_locked_until', None),  # diyalekt tipine gore
]


def datetime_type(dialect):
    return 'TIMESTAMP' if dialect == 'postgresql' else 'DATETIME'


if __name__ == '__main__':
    with app.app_context():
        inspector = inspect(db.engine)
        dialect = db.engine.dialect.name
        existing = {c['name'] for c in inspector.get_columns('user')}
        for col_name, col_type in COLUMNS:
            if col_name in existing:
                print(f'user.{col_name} zaten var')
                continue
            ctype = datetime_type(dialect) if col_type is None else col_type
            with db.engine.begin() as conn:
                conn.execute(text(f'ALTER TABLE "user" ADD COLUMN {col_name} {ctype}'))
            print(f'user.{col_name} eklendi ({ctype})')
    print('Migration tamamlandi!')
