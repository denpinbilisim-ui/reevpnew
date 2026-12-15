# -*- coding: utf-8 -*-
"""Splash suresi (admin panel) testleri"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import app, db, SiteSetting, User


def main():
    with app.app_context():
        client = app.test_client()

        # 1) Mevcut degeri oku
        r = client.get('/api/splash-image')
        d = r.get_json()
        print('API (mevcut):', r.status_code, d)
        assert d['success'] and isinstance(d['duration_ms'], int)
        assert 500 <= d['duration_ms'] <= 60000
        initial = d['duration_ms']
        print('Mevcut sure:', initial, 'ms')

        # 2) Admin session
        admin = User.query.filter_by(is_admin=True).first()
        assert admin, 'admin kullanici yok'
        with client.session_transaction() as sess:
            sess['_user_id'] = str(admin.id)
            sess['_fresh'] = True
        print('Admin session OK')

        # 3) Sure guncelle (4 saniye)
        r = client.post('/admin/splash_duration', data={'duration': '4'})
        d = r.get_json()
        print('POST duration=4:', r.status_code, d)
        assert d['success'] and d['duration_ms'] == 4000

        # 4) API yeni degeri dondurmeli
        r = client.get('/api/splash-image')
        d = r.get_json()
        print('API (4sn):', d)
        assert d['duration_ms'] == 4000

        # 5) Sinir degerleri: 0.1sn -> 500ms, 999sn -> 60000ms
        r = client.post('/admin/splash_duration', data={'duration': '0.1'})
        assert r.get_json()['duration_ms'] == 500
        r = client.post('/admin/splash_duration', data={'duration': '999'})
        assert r.get_json()['duration_ms'] == 60000
        print('Sinir degerleri OK')

        # 6) Gecersiz deger
        r = client.post('/admin/splash_duration', data={'duration': 'abc'})
        print('Gecersiz:', r.status_code, r.get_json())
        assert r.status_code == 400

        # 7) Admin sayfasi yeni alani gosteriyor mu
        r = client.get('/admin')
        html = r.get_data(as_text=True)
        assert 'splashDurationForm' in html, 'form bulunamadi'
        assert 'value="60.0"' in html or 'value="60"' in html, 'mevcut deger gorunmuyor'
        print('Admin sayfasi: form ve mevcut deger (60sn) render ediliyor')

        # Temizlik: onceki degere geri don
        if initial == 2500:
            SiteSetting.query.filter_by(key='splash_duration').delete()
        else:
            s = SiteSetting.query.filter_by(key='splash_duration').first()
            s.value = str(initial)
        db.session.commit()
        r = client.get('/api/splash-image')
        assert r.get_json()['duration_ms'] == initial
        print(f'Temizlik OK - onceki degere donuldu ({initial}ms)')

        print('TUM TESTLER GECTI')


if __name__ == '__main__':
    main()
