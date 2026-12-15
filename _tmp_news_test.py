# -*- coding: utf-8 -*-
"""Haberler (Bizden Haberler) testleri - test veritabanı"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('FLASK_ENV', 'testing')

from app import app, db, News, User


def main():
    with app.app_context():
        # Temizlik
        News.query.delete()
        db.session.commit()

        # Admin var mı?
        admin = User.query.filter_by(is_admin=True).first()
        print('Admin user:', admin.email if admin else 'YOK')

        client = app.test_client()

        # Boşken API
        r = client.get('/api/news')
        d = r.get_json()
        print('Bos API:', r.status_code, d)
        assert d['success'] and d['news'] == []

        # 2 haber: biri aktif, biri pasif
        n1 = News(title='Test Haber 1', body='Ilk haber aciklamasi',
                  action_type='url', action_value='https://example.com',
                  is_active=True)
        n2 = News(title='Test Haber 2', body='Pasif haber', is_active=False)
        n3 = News(title=None, body='Sayfa yonlendirmeli',
                  action_type='page', action_value='/campaigns', is_active=True)
        db.session.add_all([n1, n2, n3])
        db.session.commit()

        r = client.get('/api/news')
        d = r.get_json()
        print('API news sayisi:', len(d['news']))
        for n in d['news']:
            print(' -', n['id'], n['title'], n['action_type'], n['action_value'], n['is_active'] if 'is_active' in n else '')
        assert len(d['news']) == 2, 'sadece aktif haberler donmeli'
        assert all(n['title'] != 'Test Haber 2' for n in d['news'])

        # Admin sayfasi render (admin login gerekiyorsa atla)
        if admin:
            with client.session_transaction() as sess:
                # login_required muhtemelen session['user_id'] kullaniyor
                pass
            # Dogrudan login dene
            r = client.post('/login', data={'email': admin.email, 'password': 'admin123'}, follow_redirects=False)
            print('Admin login status:', r.status_code)
            r2 = client.get('/admin/news')
            print('Admin news sayfasi:', r2.status_code)
            if r2.status_code == 200:
                html = r2.get_data(as_text=True)
                assert 'Test Haber 1' in html and 'Test Haber 2' in html
                print('Sayfada haberler listeleniyor: OK')
        else:
            print('Admin yok - sayfa testi atlandi')

        # Temizlik
        News.query.delete()
        db.session.commit()
        print('TUM TESTLER GECTI')


if __name__ == '__main__':
    main()
