# -*- coding: utf-8 -*-
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('FLASK_ENV', 'testing')

from app import app, db, News, User

with app.app_context():
    admin = User.query.filter_by(is_admin=True).first()
    item = News(title='Sayfa Test Haberi', body='Admin sayfasi render testi',
                is_active=True)
    db.session.add(item)
    db.session.commit()
    nid = item.id
    admin_id = admin.id

client = app.test_client()
with client.session_transaction() as sess:
    sess['_user_id'] = str(admin_id)
    sess['_fresh'] = True

r = client.get('/admin/news')
print('GET /admin/news:', r.status_code)
if r.status_code == 200:
    html = r.get_data(as_text=True)
    print('Haber listede mi:', 'Sayfa Test Haberi' in html)
    print('Form var mi:', 'Yeni Haber' in html)

r = client.post(f'/admin/news/{nid}/toggle')
print('toggle:', r.status_code, r.get_json())

r = client.post(f'/admin/news/{nid}/delete')
print('delete:', r.status_code, r.get_json())

with app.app_context():
    item = News.query.get(nid)
    print('silindi mi:', item is None)
