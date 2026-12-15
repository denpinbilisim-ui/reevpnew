#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Çark kampanyası migration'ı:
- user tablosuna wheel_grant_count kolonu ekler
- wheel_prize tablosuna campaign_key kolonu ekler

DATABASE_URL varsa PostgreSQL, yoksa instance/cafe_loyalty.db (SQLite) kullanir.
"""

import os
from dotenv import load_dotenv

load_dotenv()


def migrate_postgres(database_url):
    try:
        import psycopg2 as pg
    except ImportError:
        import psycopg as pg

    # SQLAlchemy formatini ('postgresql+psycopg://...') psycopg2'nin anlayacagi
    # formata cevir
    if '+' in database_url.split('://', 1)[0]:
        scheme = database_url.split('://', 1)[0].split('+', 1)[0]
        database_url = scheme + '://' + database_url.split('://', 1)[1]

    conn = pg.connect(database_url)
    try:
        cur = conn.cursor()
        cur.execute(
            'ALTER TABLE "user" ADD COLUMN IF NOT EXISTS '
            'wheel_grant_count INTEGER DEFAULT 0'
        )
        print('"user".wheel_grant_count eklendi (veya zaten vardi)')

        cur.execute(
            'ALTER TABLE wheel_prize ADD COLUMN IF NOT EXISTS '
            'campaign_key VARCHAR(20)'
        )
        print('wheel_prize.campaign_key eklendi (veya zaten vardi)')
        conn.commit()
    finally:
        conn.close()


def migrate_sqlite(db_path):
    import sqlite3

    if not os.path.exists(db_path):
        print('Veritabani dosyasi bulunamadi:', db_path)
        return

    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()

    cursor.execute('PRAGMA table_info("user")')
    user_cols = [c[1] for c in cursor.fetchall()]
    if 'wheel_grant_count' not in user_cols:
        cursor.execute(
            'ALTER TABLE "user" ADD COLUMN wheel_grant_count INTEGER DEFAULT 0')
        print('"user".wheel_grant_count eklendi')
    else:
        print('"user".wheel_grant_count zaten mevcut')

    cursor.execute('PRAGMA table_info(wheel_prize)')
    prize_cols = [c[1] for c in cursor.fetchall()]
    if 'campaign_key' not in prize_cols:
        cursor.execute(
            'ALTER TABLE wheel_prize ADD COLUMN campaign_key VARCHAR(20)')
        print('wheel_prize.campaign_key eklendi')
    else:
        print('wheel_prize.campaign_key zaten mevcut')

    conn.commit()
    conn.close()


if __name__ == '__main__':
    database_url = os.environ.get('DATABASE_URL')
    if database_url:
        print('PostgreSQL migration calistiriliyor...')
        migrate_postgres(database_url)
    else:
        print('DATABASE_URL yok, SQLite migration calistiriliyor...')
        migrate_sqlite(os.path.join('instance', 'cafe_loyalty.db'))
    print('Migration tamamlandi!')
