#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Çark haftalık sınır migration'ı:
- wheel_spin tablosundaki unique_user_week_spin (user_id, week_start) kısıtını kaldırır
  (çark hakkı olan müşteri aynı hafta içinde birden çok kez çevirebilsin)

.env'deki DATABASE_URL hangi veritabanını gösteriyorsa (PostgreSQL veya SQLite) onda çalışır.
"""

from sqlalchemy import inspect, text

from app import app, db, WheelSpin

if __name__ == '__main__':
    with app.app_context():
        uniques = inspect(db.engine).get_unique_constraints('wheel_spin')
        has_constraint = any(set(u['column_names']) == {'user_id', 'week_start'} for u in uniques)
        if not has_constraint:
            print('wheel_spin haftalik kisiti zaten yok')
        elif db.engine.dialect.name == 'sqlite':
            # SQLite kısıt silemez: tablo kısıtsız olarak yeniden oluşturulur
            columns = ', '.join(c.name for c in WheelSpin.__table__.columns)
            with db.engine.begin() as conn:
                conn.execute(text('ALTER TABLE wheel_spin RENAME TO wheel_spin_old'))
                WheelSpin.__table__.create(conn)
                conn.execute(text(f'INSERT INTO wheel_spin ({columns}) SELECT {columns} FROM wheel_spin_old'))
                old_count = conn.execute(text('SELECT COUNT(*) FROM wheel_spin_old')).scalar()
                new_count = conn.execute(text('SELECT COUNT(*) FROM wheel_spin')).scalar()
                if old_count != new_count:
                    raise RuntimeError(f'Kayit sayisi uyusmuyor: {old_count} != {new_count}')
                conn.execute(text('DROP TABLE wheel_spin_old'))
            print(f'wheel_spin haftalik kisiti kaldirildi ({new_count} kayit korundu)')
        else:
            with db.engine.begin() as conn:
                conn.execute(text('ALTER TABLE wheel_spin DROP CONSTRAINT IF EXISTS unique_user_week_spin'))
            print('wheel_spin haftalik kisiti kaldirildi')
    print('Migration tamamlandi!')
