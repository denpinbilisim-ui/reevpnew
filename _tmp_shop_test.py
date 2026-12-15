# -*- coding: utf-8 -*-
"""Magaza + PayTR testleri - gecici sqlite veritabani (gercek DB'ye dokunmaz)"""
import os
import sys
import tempfile
import base64
import hmac
import hashlib
from unittest import mock

sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_tmp_db = os.path.join(tempfile.mkdtemp(), 'shop_test.db')
os.environ['DATABASE_URL'] = 'sqlite:///' + _tmp_db.replace('\\', '/')
os.environ['PAYTR_MERCHANT_ID'] = '123456'
os.environ['PAYTR_MERCHANT_KEY'] = 'testkey'
os.environ['PAYTR_MERCHANT_SALT'] = 'testsalt'

import app as app_module
from app import app, db, User, ShopProduct, ShopOrder

assert 'shop_test.db' in app.config['SQLALCHEMY_DATABASE_URI']


def cb_hash(oid, status, total):
    return base64.b64encode(hmac.new(b'testkey', (oid + 'testsalt' + status + total).encode(), hashlib.sha256).digest()).decode()


def main():
    with app.app_context():
        admin = User(name='Admin', email='admin@test.local', phone='1', is_admin=True, is_verified=True)
        admin.set_password('pw')
        u = User(name='Musteri', email='m@test.local', phone='5550000000', is_verified=True)
        u.set_password('pw')
        u.generate_auth_token()
        other = User(name='Diger', email='d@test.local', phone='2', is_verified=True)
        other.set_password('pw')
        other.generate_auth_token()
        db.session.add_all([admin, u, other])
        db.session.commit()
        H = {'Authorization': 'Bearer ' + u.auth_token}
        H2 = {'Authorization': 'Bearer ' + other.auth_token}
        uid = u.id

        c = app.test_client()

        # --- Admin: urun ekleme
        assert c.get('/admin/shop').status_code == 302  # login gerekli
        c.post('/login', data={'email': 'admin@test.local', 'password': 'pw'})
        r = c.get('/admin/shop')
        assert r.status_code == 200, r.status_code
        r = c.post('/admin/shop', data={'name': 'Filtre Kahve 250 gr', 'price': '349,90', 'stock': '5',
                                        'description': 'Çekirdek', 'is_active': 'on', 'sort_order': '1'})
        r = c.post('/admin/shop', data={'name': 'Kupa "Özel"', 'price': '200', 'stock': '', 'is_active': 'on'})
        r = c.post('/admin/shop', data={'name': 'Pasif', 'price': '10'})
        r = c.post('/admin/shop', data={'name': 'Hatali', 'price': 'abc', 'is_active': 'on'})
        assert ShopProduct.query.count() == 3
        kahve = ShopProduct.query.filter_by(name='Filtre Kahve 250 gr').first()
        kupa = ShopProduct.query.filter(ShopProduct.name.like('Kupa%')).first()
        assert str(kahve.price) == '349.90' and kahve.stock == 5 and kupa.stock is None
        html = c.get('/admin/shop').get_data(as_text=True)
        assert 'Filtre Kahve 250 gr' in html and 'Sınırsız' in html
        # guncelle + toggle
        c.post(f'/admin/shop/products/{kupa.id}/update', data={'name': 'Kupa', 'price': '199.5', 'is_active': 'on'})
        db.session.refresh(kupa)
        assert kupa.name == 'Kupa' and str(kupa.price) == '199.50'
        assert c.post(f'/admin/shop/products/{kupa.id}/toggle').get_json()['is_active'] is False
        assert c.post(f'/admin/shop/products/{kupa.id}/toggle').get_json()['is_active'] is True
        print('admin urun yonetimi OK')

        # --- Mobil API
        api = app.test_client()
        d = api.get('/api/shop/products').get_json()
        assert d['success'] and [p['name'] for p in d['products']] == ['Kupa', 'Filtre Kahve 250 gr'], d
        delivery = {'name': 'Ayşe Öz', 'phone': '5551112233', 'city': 'İstanbul', 'district': 'Kadıköy', 'address': 'Çiçek Sk. No:1'}
        body = {'items': [{'product_id': kahve.id, 'quantity': 2}, {'product_id': kupa.id, 'quantity': 1}], 'delivery': delivery}

        assert api.post('/api/shop/orders', json=body).status_code == 401
        assert api.post('/api/shop/orders', json={**body, 'user_id': uid}).status_code == 401  # user_id fallback yok
        assert api.post('/api/shop/orders', json={**body, 'items': []}, headers=H).status_code == 400
        assert api.post('/api/shop/orders', json={**body, 'items': [{'product_id': kahve.id, 'quantity': 6}]}, headers=H).status_code == 400
        assert api.post('/api/shop/orders', json={**body, 'items': [{'product_id': kahve.id, 'quantity': 0}]}, headers=H).status_code == 400
        assert api.post('/api/shop/orders', json={**body, 'delivery': {**delivery, 'address': ' '}}, headers=H).status_code == 400
        pasif = ShopProduct.query.filter_by(name='Pasif').first()
        assert api.post('/api/shop/orders', json={**body, 'items': [{'product_id': pasif.id, 'quantity': 1}]}, headers=H).status_code == 400
        assert ShopOrder.query.count() == 0

        r = api.post('/api/shop/orders', json=body, headers=H)
        d = r.get_json()
        assert r.status_code == 200 and d['success'], d
        assert abs(d['order']['total_amount'] - 899.30) < 1e-9, d['order']['total_amount']
        assert d['order']['city'] == 'İstanbul'
        order = ShopOrder.query.one()
        oid, order_id = order.merchant_oid, order.id
        assert d['payment_url'].endswith('/shop/pay/' + oid) and oid.isalnum()
        # odenmemis siparis listede gorunmez; baskasi goremez
        assert api.get('/api/shop/orders', headers=H).get_json()['orders'] == []
        assert api.get(f'/api/shop/orders/{order_id}', headers=H2).status_code == 404
        assert api.get(f'/api/shop/orders/{order_id}', headers=H).get_json()['order']['status'] == 'pending_payment'
        print('siparis olusturma OK')

        # --- Odeme sayfasi (PayTR get-token mock)
        captured = {}

        def fake_post(url, data=None, timeout=None):
            captured.update(url=url, data=data)
            return mock.Mock(json=lambda: {'status': 'success', 'token': 'TOKEN123'})

        with mock.patch.object(app_module.external_requests, 'post', fake_post):
            r = api.get('/shop/pay/' + oid)
        html = r.get_data(as_text=True)
        assert r.status_code == 200 and 'odeme/guvenli/TOKEN123' in html, html[:300]
        p = captured['data']
        assert captured['url'] == 'https://www.paytr.com/odeme/api/get-token'
        assert p['payment_amount'] == '89930' and p['merchant_oid'] == oid and p['email'] == 'm@test.local'
        hs = ('123456' + p['user_ip'] + oid + p['email'] + '89930' + p['user_basket'] + '0' + '0' + 'TL' + '0')
        assert p['paytr_token'] == base64.b64encode(hmac.new(b'testkey', (hs + 'testsalt').encode(), hashlib.sha256).digest()).decode()
        import json as _json
        assert _json.loads(base64.b64decode(p['user_basket'])) == [['Filtre Kahve 250 gr', '349.90', 2], ['Kupa', '199.50', 1]]
        assert p['merchant_ok_url'].endswith('/shop/payment/success')

        with mock.patch.object(app_module.external_requests, 'post',
                               lambda *a, **k: mock.Mock(json=lambda: {'status': 'failed', 'reason': 'x'})):
            r = api.get('/shop/pay/' + oid)
        assert 'iframe' not in r.get_data(as_text=True) and 'Ödeme başlatılamadı' in r.get_data(as_text=True)
        assert api.get('/shop/pay/YOK').status_code == 404
        assert api.get('/shop/payment/success').status_code == 200
        assert api.get('/shop/payment/fail').status_code == 200
        print('odeme sayfasi OK')

        # --- Callback
        r = api.post('/paytr/callback', data={'merchant_oid': oid, 'status': 'success', 'total_amount': '89930', 'hash': 'sahte'})
        assert r.status_code == 400
        # tutar/durum degistirilmis ama eski hash
        r = api.post('/paytr/callback', data={'merchant_oid': oid, 'status': 'success', 'total_amount': '89930',
                                              'hash': cb_hash(oid, 'failed', '89930')})
        assert r.status_code == 400
        db.session.expire_all()
        assert db.session.get(ShopOrder, order_id).status == 'pending_payment'

        # once basarisiz bildirim, sonra basarili
        r = api.post('/paytr/callback', data={'merchant_oid': oid, 'status': 'failed', 'total_amount': '89930',
                                              'failed_reason_msg': 'Yetersiz bakiye', 'hash': cb_hash(oid, 'failed', '89930')})
        assert r.status_code == 200 and r.get_data(as_text=True) == 'OK'
        db.session.expire_all()
        assert db.session.get(ShopOrder, order_id).status == 'failed'
        assert db.session.get(ShopProduct, kahve.id).stock == 5

        for _ in range(2):  # tekrarlanan bildirim stok dusmez
            r = api.post('/paytr/callback', data={'merchant_oid': oid, 'status': 'success', 'total_amount': '89930',
                                                  'hash': cb_hash(oid, 'success', '89930')})
            assert r.status_code == 200 and r.get_data(as_text=True) == 'OK'
        db.session.expire_all()
        o = db.session.get(ShopOrder, order_id)
        assert o.status == 'paid' and o.paid_at and o.failed_reason is None
        assert db.session.get(ShopProduct, kahve.id).stock == 3
        assert db.session.get(ShopProduct, kupa.id).stock is None
        # basarili sonrasi gelen 'failed' siparisi bozmaz
        api.post('/paytr/callback', data={'merchant_oid': oid, 'status': 'failed', 'total_amount': '89930',
                                          'hash': cb_hash(oid, 'failed', '89930')})
        db.session.expire_all()
        assert db.session.get(ShopOrder, order_id).status == 'paid'
        # bilinmeyen siparis: OK doner
        assert api.post('/paytr/callback', data={'merchant_oid': 'X1', 'status': 'success', 'total_amount': '1',
                                                 'hash': cb_hash('X1', 'success', '1')}).get_data(as_text=True) == 'OK'
        # odenmis siparisin odeme sayfasi sonuca yonlenir
        r = api.get('/shop/pay/' + oid)
        assert r.status_code == 302 and r.headers['Location'].endswith('/shop/payment/success')
        orders = api.get('/api/shop/orders', headers=H).get_json()['orders']
        assert len(orders) == 1 and orders[0]['status_label'] == 'Ödendi' and len(orders[0]['items']) == 2
        assert api.get('/api/shop/orders', headers=H2).get_json()['orders'] == []
        print('callback OK')

        # --- Admin siparis yonetimi
        html = c.get('/admin/shop/orders').get_data(as_text=True)
        assert 'Ayşe Öz' in html and 'Kadıköy' in html and f'#{order_id}' in html
        for s in ('paid', 'unpaid', 'all', 'delivered', 'sacma'):
            assert c.get('/admin/shop/orders?status=' + s).status_code == 200
        c.post(f'/admin/shop/orders/{order_id}/update', data={'status': 'shipped', 'tracking_company': 'Yurtiçi', 'tracking_number': 'TR123'})
        db.session.expire_all()
        o = db.session.get(ShopOrder, order_id)
        assert o.status == 'shipped' and o.tracking_number == 'TR123' and o.shipped_at
        c.post(f'/admin/shop/orders/{order_id}/update', data={'status': 'pending_payment'})
        db.session.expire_all()
        assert db.session.get(ShopOrder, order_id).status == 'shipped'
        c.post(f'/admin/shop/orders/{order_id}/update', data={'status': 'cancelled'})
        db.session.expire_all()
        assert db.session.get(ShopOrder, order_id).status == 'cancelled'
        assert db.session.get(ShopProduct, kahve.id).stock == 5  # stok iade
        d = api.get(f'/api/shop/orders/{order_id}', headers=H).get_json()['order']
        assert d['status'] == 'cancelled'

        # odenmemis siparis admin tarafindan degistirilemez
        r = api.post('/api/shop/orders', json=body, headers=H)
        oid2_id = r.get_json()['order']['id']
        c.post(f'/admin/shop/orders/{oid2_id}/update', data={'status': 'paid'})
        db.session.expire_all()
        assert db.session.get(ShopOrder, oid2_id).status == 'pending_payment'

        # urun silme: gecmis siparis kalemleri korunur
        assert c.post(f'/admin/shop/products/{kahve.id}/delete').get_json()['success']
        db.session.expire_all()
        assert db.session.get(ShopProduct, kahve.id) is None
        assert [i.product_name for i in db.session.get(ShopOrder, order_id).items][0] == 'Filtre Kahve 250 gr'
        html = c.get('/admin').get_data(as_text=True)
        assert '/admin/shop/orders' in html and 'Mağaza' in html
        # admin olmayan erisemez (ayni app context'te g paylasildigi icin en sonda)
        nc = app.test_client()
        nc.post('/login', data={'email': 'm@test.local', 'password': 'pw'})
        assert nc.post(f'/admin/shop/products/{kupa.id}/delete').status_code == 403
        assert nc.get('/admin/shop/orders').status_code == 302
        print('admin siparis yonetimi OK')
        print('TUM TESTLER GECTI')


if __name__ == '__main__':
    main()
