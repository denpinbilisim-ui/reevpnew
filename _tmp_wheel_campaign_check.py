# -*- coding: utf-8 -*-
"""Aktif kampanya yokken /scan_qr wheel_campaign donuyor mu testi"""
from app import app, db, SiteSetting, User, CustomerQR, Branch, get_turkey_time

with app.app_context():
    # Sube bul
    branch = Branch.query.filter_by(is_active=True).first()
    print('branch:', branch.name if branch else None)

    # Test musterisinin kullanilmamis QR'i
    user = User.query.filter_by(email='wheeltest@test.local').first()
    if not user:
        user = User(name='T', email='t2@t.local', phone='1')
        user.set_password('x'); user.is_verified = True
        db.session.add(user); db.session.commit()

    qr = CustomerQR.query.filter_by(customer_id=user.id, is_used=False).first()
    if not qr:
        qr = CustomerQR(customer_id=user.id, code='TESTQR_NO CAMP')
        db.session.add(qr); db.session.commit()

    setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
    old = setting.value if setting else ''

    c = app.test_client()
    with c.session_transaction() as sess:
        sess['branch_id'] = branch.id

    try:
        # 1) Kampanya pasif
        if setting:
            setting.value = ''
        else:
            db.session.add(SiteSetting(key='wheel_active_campaign', value=''))
        db.session.commit()

        qr.is_used = False
        db.session.commit()
        r = c.post('/scan_qr', json={'qr_code': qr.code})
        d = r.get_json()
        print('pasif kampanya -> wheel_campaign:', d.get('wheel_campaign'), '| success:', d.get('success'))

        # 2) Kampanya aktif
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        setting.value = 'yilbasi'
        db.session.commit()
        qr.is_used = False
        db.session.commit()
        r = c.post('/scan_qr', json={'qr_code': qr.code})
        d = r.get_json()
        print('aktif kampanya -> wheel_campaign:', d.get('wheel_campaign'), '| success:', d.get('success'))
    finally:
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        if setting:
            setting.value = old
        db.session.commit()
        # temizlik
        CustomerQR.query.filter_by(code='TESTQR_NO CAMP').delete()
        db.session.commit()
