# -*- coding: utf-8 -*-
"""Coklu gorsel haber testleri"""
import io
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('FLASK_ENV', 'testing')

from app import app, db, News, NewsImage, User

# kucuk gecerli PNG'ler
PNG = bytes.fromhex(
    '89504e470d0a1a0a0000000d494844520000000100000001080600000'
    '01f15c4890000000d49444154789c626001000000ffff030000060005'
    '57bfabd40000000049454e44ae426082'
)

with app.app_context():
    admin = User.query.filter_by(is_admin=True).first()
    aid = admin.id

client = app.test_client()
with client.session_transaction() as sess:
    sess['_user_id'] = str(aid)
    sess['_fresh'] = True

# 3 gorselli haber olustur
r = client.post('/admin/news', data={
    'title': 'Coklu Gorsel Test',
    'body': 'Uc gorselli haber',
    'action_type': 'none',
    'is_active': 'y',
    'images': [
        (io.BytesIO(PNG), 'a.png'),
        (io.BytesIO(PNG), 'b.png'),
        (io.BytesIO(PNG), 'c.png'),
    ],
}, content_type='multipart/form-data', follow_redirects=False)
print('POST:', r.status_code)

with app.app_context():
    n = News.query.filter_by(title='Coklu Gorsel Test').first()
    print('news_id:', n.id if n else None)
    print('images tablosu:', NewsImage.query.filter_by(news_id=n.id).count() if n else 0)
    d = n.to_dict('http://test/')
    print('image_urls:', len(d['image_urls']))
    print('image_url (ilk):', d['image_url'])

# API kontrolu
r = client.get('/api/news')
d = r.get_json()
hit = [x for x in d['news'] if x['title'] == 'Coklu Gorsel Test']
print('API image_urls sayisi:', len(hit[0]['image_urls']) if hit else 'YOK')

# temizlik
with app.app_context():
    n = News.query.filter_by(title='Coklu Gorsel Test').first()
    if n:
        for fn in n.image_filenames():
            p = os.path.join(app.config['UPLOAD_FOLDER'], fn)
            if os.path.exists(p):
                os.remove(p)
        db.session.delete(n)
        db.session.commit()
        print('temizlendi')
