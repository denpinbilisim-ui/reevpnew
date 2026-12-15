# -*- coding: utf-8 -*-
from app import app

c = app.test_client()
r = c.post('/login', data={'email': 'tmpadmin@test.local', 'password': 'tmp1234'})
print('login:', r.status_code)

r = c.get('/admin/wheel')
html = r.data.decode('utf-8', errors='replace')
print('admin_wheel:', r.status_code)
print('  hediye secenegi:', 'Hediye (serbest)' in html)
print('  stok alani:', 'name="stock"' in html)
print('  teslimat bolumu:', 'Hediye Teslimatları' in html)
print('  info checkbox:', 'info_address' in html)

r = c.get('/admin/wheel/deliveries')
print('deliveries:', r.status_code, r.get_json())

# Admin API: hediye ödülü oluştur
r = c.post('/admin/wheel/create_prize', data={
    'name': 'ADM_TEST Kulaklık',
    'prize_type': 'gift',
    'color': '#ff0000',
    'weight': '5',
    'is_active': 'true',
    'campaign_key': '',
    'stock': '3',
    'required_info': 'name,phone,address,note',
})
d = r.get_json()
print('create gift prize:', d.get('success'), d.get('message'), '| stock:', d.get('prize', {}).get('stock'), '| info:', d.get('prize', {}).get('required_info'))

if d.get('success'):
    pid = d['prize']['id']
    # stok güncelle
    r = c.post(f'/admin/wheel/prize/{pid}/stock', json={'stock': 10})
    print('stock update:', r.get_json())
    # sil
    r = c.delete(f'/admin/wheel/prize/{pid}/delete')
    print('delete:', r.get_json())
