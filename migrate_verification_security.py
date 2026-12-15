#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Doğrulama/şifre sıfırlama güvenlik kolonları:
- user: verification_attempts, verification_expires_at
- password_reset_request: attempts

.env'deki DATABASE_URL hangi veritabanını gösteriyorsa (PostgreSQL veya SQLite) onda çalışır.
"""

from sqlalchemy import inspect, text

from app import app, db

COLUMNS = {
    'user': [
        ('verification_attempts', 'INTEGER DEFAULT 0'),
        ('verification_expires_at', None),  # diyalekt tipine göre
    ],
    'password_reset_request': [
        ('attempts', 'INTEGER DEFAULT 0'),
    ],
}


def datetime_type(dialect):
    return 'TIMESTAMP' if dialect == 'postgresql' else 'DATETIME'


if __name__ == '__main__':
    with app.app_context():
        inspector = inspect(db.engine)
        dialect = db.engine.dialect.name
        for table, cols in COLUMNS.items():
            existing = {c['name'] for c in inspector.get_columns(table)}
            for col_name, col_type in cols:
                if col_name in existing:
                    print(f'{table}.{col_name} zaten var')
                    continue
                ctype = datetime_type(dialect) if col_type is None else col_type
                quoted = f'"{table}"' if dialect == 'postgresql' else table
                with db.engine.begin() as conn:
                    conn.execute(text(f'ALTER TABLE {quoted} ADD COLUMN {col_name} {ctype}'))
                print(f'{table}.{col_name} eklendi ({ctype})')
    print('Migration tamamlandi!')
