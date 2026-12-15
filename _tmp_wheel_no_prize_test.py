# -*- coding: utf-8 -*-
"""Kampanya aktif ama odul yok -> wheel_campaign null + grant reddi"""
from app import app, db, SiteSetting, User, CustomerQR, Branch, WheelPrize
import uuid

with app.app_context():
    branch = Branch.query.filter_by(is_active=True).first()
    user = User.query.filter_by(email='wheeltest@test.local').first()

    # Kampanya havuzundaki (yilbasi) odulleri geçici pasife al
    prizes = WheelPrize.query.filter_by(campaign_key='yilbasi').all()
    old_states = {p.id: (p.is_active, p.stock) for p in prizes}
    for p in prizes:
        p.is_active = False
    # Stok=0 senaryosu da test et: biri aktif ama stok 0
    if prizes:
        prizes[0].is_active = True
        prizes[0].stock = 0
    setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
    old_setting = setting.value if setting else ''
    if setting:
        setting.value = 'yilbasi'
    db.session.commit()

    c = app.test_client()
    with c.session_transaction() as sess:
        sess['branch_id'] = branch.id

    try:
        qr = CustomerQR(customer_id=user.id, code=f'TESTQR_{uuid.uuid4().hex[:8]}')
        db.session.add(qr); db.session.commit()

        r = c.post('/scan_qr', json={'qr_code': qr.code})
        d = r.get_json()
        print('scan_qr wheel_campaign (odul yok):', d.get('wheel_campaign'))
        assert d.get('wheel_campaign') is None, 'Odul yokken wheel_campaign donmemeli!'

        # Dogrudan grant denemesi de reddedilmeli
        r = c.post('/branch/grant_wheel_spin', json={'qr_id': d['qr_id'], 'amount': 9999, 'receipt_no': 'X1'})
        dd = r.get_json()
        print('grant (odul yok):', dd.get('success'), '|', dd.get('error'))
        assert dd.get('success') == False

        # Simdi bir odulu aktif+stoklu yap -> wheel_campaign donmeli
        if prizes:
            prizes[0].is_active = True
            prizes[0].stock = None
            db.session.commit()
            qr2 = CustomerQR(customer_id=user.id, code=f'TESTQR_{uuid.uuid4().hex[:8]}')
            db.session.add(qr2); db.session.commit()
            r = c.post('/scan_qr', json={'qr_code': qr2.code})
            d2 = r.get_json()
            print('scan_qr wheel_campaign (odul var):', d2.get('wheel_campaign'))
            assert d2.get('wheel_campaign') is not None

        print('\nTEST GECTI')
    finally:
        for p in prizes:
            p.is_active, p.stock = old_states[p.id]
        if setting:
            setting.value = old_setting
        db.session.commit()
        CustomerQR.query.filter(CustomerQR.code.like('TESTQR_%')).delete()
        db.session.commit()
