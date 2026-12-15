# -*- coding: utf-8 -*-
"""Login arka plan (resim/video) testleri"""
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from app import app, db, SiteSetting, User

PNG = bytes.fromhex(
    '89504e470d0a1a0a0000000d494844520000000100000001080600000'
    '01f15c4890000000d49444154789c626001000000ffff030000060005'
    '57bfabd40000000049454e44ae426082'
)
MP4 = b'\x00\x00\x00\x18ftypmp42' + b'\x00' * 100  # minimal mp4 header

with app.app_context():
    admin = User.query.filter_by(is_admin=True).first()
    assert admin

client = app.test_client()
with client.session_transaction() as sess:
    sess['_user_id'] = str(admin.id)
    sess['_fresh'] = True

# 1) Bosken API
r = client.get('/api/login-background')
d = r.get_json()
print('API (bos):', d)
assert d['success'] and d['type'] is None and d['url'] is None

# 2) Resim yukle
r = client.post('/admin/upload_login_background', data={
    'login_background': (io.BytesIO(PNG), 'test_bg.png'),
}, content_type='multipart/form-data')
d = r.get_json()
print('Upload PNG:', r.status_code, d)
assert d['success'] and d['type'] == 'image'

r = client.get('/api/login-background')
d = r.get_json()
print('API (resim):', d)
assert d['type'] == 'image' and d['url'] and 'login_bg_' in d['url']

# 3) Video yukle (resmin yerine gecer)
r = client.post('/admin/upload_login_background', data={
    'login_background': (io.BytesIO(MP4), 'test_bg.mp4'),
}, content_type='multipart/form-data')
d = r.get_json()
print('Upload MP4:', r.status_code, d)
assert d['success'] and d['type'] == 'video'

r = client.get('/api/login-background')
d = r.get_json()
print('API (video):', d)
assert d['type'] == 'video' and d['url'].endswith('.mp4')

# 4) Gecersiz format
r = client.post('/admin/upload_login_background', data={
    'login_background': (io.BytesIO(b'PK\x03\x04fake'), 'evil.exe'),
}, content_type='multipart/form-data')
print('Gecersiz:', r.status_code, r.get_json())
assert r.status_code == 400

# 5) Sil -> varsayilana don
r = client.post('/admin/delete_login_background')
print('Delete:', r.status_code, r.get_json())
assert r.get_json()['success']

r = client.get('/api/login-background')
d = r.get_json()
print('API (silindi):', d)
assert d['type'] is None and d['url'] is None

# 6) Admin sayfasi render + form var mi
r = client.get('/admin')
html = r.get_data(as_text=True)
assert 'loginBgForm' in html and 'login_background' in html
print('Admin sayfasi: form mevcut')

print('TUM TESTLER GECTI')
