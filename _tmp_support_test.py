# -*- coding: utf-8 -*-
import os, sys, tempfile
fd, path = tempfile.mkstemp(suffix='.db'); os.close(fd); os.unlink(path)
os.environ['DATABASE_URL'] = 'sqlite:///' + path.replace('\\', '/')
sys.path.insert(0, '.')
from app import app, db, User, Message

with app.app_context():
    db.create_all()
    admin = User(email='adm@t.com', name='Admin', phone='1', is_admin=True, is_verified=True)
    admin.set_password('a12345')
    u = User(email='u@t.com', name='Üye Şahin', phone='2', is_verified=True)
    u.set_password('x12345')
    u.generate_auth_token()
    db.session.add_all([admin, u]); db.session.commit()
    tok = u.auth_token
    uid = u.id
    admin_id = admin.id

c = app.test_client()
H = {'Authorization': f'Bearer {tok}'}

# Türkçe karakterli destek talebi (nested map ile korunuyor)
r = c.post('/api/support-request', json={
    'user_id': uid,
    'support': {'subject': 'Şifre sorunu yaşanıyor', 'message': 'Ödeme ekranında hata alıyorum, çözüm bekliyorum.'}
}, headers=H)
print('support-request:', r.status_code, r.get_json())
assert r.status_code == 200

with app.app_context():
    msgs = Message.query.filter_by(recipient_id=admin_id).all()
    assert len(msgs) == 1
    print('mesaj:', msgs[0].title, '|', msgs[0].content[:60], '| is_admin_message:', msgs[0].is_admin_message)

# Eksik alan -> 400
r = c.post('/api/support-request', json={'support': {'subject': '', 'message': 'x'*20}}, headers=H)
print('eksik:', r.status_code)
assert r.status_code == 400

# Tokensiz -> 401 (bearer var ama user_id fallback da calisir, user_id yoksa 401)
r = c.post('/api/support-request', json={'support': {'subject': 'a', 'message': 'b'*15}})
print('tokensiz:', r.status_code)
assert r.status_code == 401

# Admin sayfasi render + toggle
with c:
    c.post('/login', data={'email': 'adm@t.com', 'password': 'a12345'})
    r = c.get('/admin/support')
    print('admin_support:', r.status_code, 'Destek Talebi' in r.get_data(as_text=True))
    assert r.status_code == 200
    with app.app_context():
        mid = Message.query.filter(Message.title.like('Destek Talebi:%')).first().id
        print('mid:', mid, 'is_read:', db.session.get(Message, mid).is_read)
    r = c.post(f'/admin/support/{mid}/toggle')
    print('toggle:', r.status_code)
    with app.app_context():
        assert db.session.get(Message, mid).is_read

    # Admin cevabı: kullanıcıya is_admin_message=True mesaj + talep okundu kalır
    r = c.post(f'/admin/support/{mid}/reply?filter=all',
               data={'reply': 'Sorununuz çözüldü, tekrar deneyin.'})
    print('reply:', r.status_code)
    with app.app_context():
        replies = Message.query.filter_by(recipient_id=uid, is_admin_message=True).all()
        assert len(replies) == 1
        assert replies[0].replied_to_id == mid
        print('kullaniciya giden:', replies[0].title, '|', replies[0].content)

    # Cevap admin sayfasında talebin altında görünüyor mu?
    r = c.get('/admin/support?filter=all')
    body = r.get_data(as_text=True)
    print('admin sayfasinda cevap:', 'Verilen Cevaplar' in body and 'Sorununuz' in body)

# Kullanıcının kendi talep listesi (GET) — yanıt talebin altında dönmeli
r = c.get('/api/support-request', headers=H)
print('talep listesi:', r.status_code, r.get_json())
assert r.status_code == 200
tk = r.get_json()['tickets']
assert len(tk) == 1 and tk[0]['subject'] == 'Şifre sorunu yaşanıyor'
assert '\n\n' not in tk[0]['content'] and tk[0]['is_read']
assert len(tk[0]['replies']) == 1 and 'Sorununuz' in tk[0]['replies'][0]['content']

# Yanıt Mesajlar ekranına DÜŞMEMELİ (replied_to_id filtrelenir)
r = c.get(f'/api/messages?user_id={uid}', headers=H)
msgs_api = r.get_json()['messages']
print('mesajlar:', len(msgs_api), [m['title'] for m in msgs_api])
assert not any('Destek Yanıtı' in (m['title'] or '') for m in msgs_api)

# Yanıt okundu olarak işaretlendi mi (kullanıcı listeyi açınca)
with app.app_context():
    assert Message.query.filter_by(recipient_id=uid, is_admin_message=True).first().is_read
print('DONE')
