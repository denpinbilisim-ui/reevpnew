# -*- coding: utf-8 -*-
"""Adisyon no + aktif kampanya yokken tutar sorulmama testi"""
from app import app, db, SiteSetting, User, CustomerQR, Branch, CampaignUsage, Transaction, get_turkey_time
import uuid

with app.app_context():
    branch = Branch.query.filter_by(is_active=True).first()
    user = User.query.filter_by(email='wheeltest@test.local').first()
    if not user:
        user = User(name='T', email='t3@t.local', phone='1')
        user.set_password('x'); user.is_verified = True
        db.session.add(user); db.session.commit()

    setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
    old = setting.value if setting else ''

    c = app.test_client()
    with c.session_transaction() as sess:
        sess['branch_id'] = branch.id

    try:
        # --- 1) Wheel grant: receipt_no zorunlu mu? ---
        # Oncelikle aktif kampanya + yeni QR
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        if setting: setting.value = 'yilbasi'
        db.session.commit()

        qr = CustomerQR(customer_id=user.id, code=f'TESTQR_{uuid.uuid4().hex[:8]}')
        db.session.add(qr); db.session.commit()

        # QR okut (puan)
        r = c.post('/scan_qr', json={'qr_code': qr.code})
        d = r.get_json()
        print('scan_qr wheel_campaign:', d.get('wheel_campaign'), '| qr_id:', d.get('qr_id'))
        assert d.get('wheel_campaign'), 'aktif kampanya yok!'

        # Adisyon no olmadan grant -> hata
        r = c.post('/branch/grant_wheel_spin', json={'qr_id': d['qr_id'], 'amount': 800})
        dd = r.get_json()
        print('receipt yok:', dd.get('success'), dd.get('error'))
        assert dd.get('success') == False and 'disyon' in (dd.get('error') or '')

        # Adisyon no ile grant -> basarili
        r = c.post('/branch/grant_wheel_spin', json={'qr_id': d['qr_id'], 'amount': 800, 'receipt_no': 'AD-2026-001'})
        dd = r.get_json()
        print('receipt ile:', dd.get('success'), dd.get('message'))
        assert dd.get('success') == True

        # Transaction aciklamasinda adisyon var mi?
        t = Transaction.query.filter_by(transaction_type='wheel_grant', user_id=user.id).order_by(Transaction.id.desc()).first()
        print('transaction desc:', t.description)
        assert 'AD-2026-001' in t.description

        # --- 2) Kampanya QR: receipt_no kaydediliyor mu? ---
        from app import Campaign, CampaignProduct
        camp = Campaign.query.filter(Campaign.is_active == True).first()
        if camp:
            # min_purchase_amount yoksa receipt yine de kaydedilmeli
            usage = CampaignUsage(
                campaign_id=camp.id, customer_id=user.id,
                qr_code=f'CAMPAIGN{camp.id}USER{user.id}_{uuid.uuid4().hex[:8]}',
                is_used=False, created_at=get_turkey_time()
            )
            db.session.add(usage); db.session.commit()
            r = c.post('/branch/use_campaign_qr', json={
                'qr_code': usage.qr_code, 'receipt_no': 'AD-TEST-55'
            })
            dd = r.get_json()
            print('campaign use:', dd.get('success'), '| receipt:', usage.receipt_no)
            db.session.refresh(usage)
            assert usage.receipt_no == 'AD-TEST-55'
            db.session.delete(usage); db.session.commit()
        else:
            print('aktif kampanya yok, campaign testi atlandi')

        # --- 3) Aktif wheel kampanya yokken wheel_campaign null mu? ---
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        if setting: setting.value = ''
        db.session.commit()
        qr2 = CustomerQR(customer_id=user.id, code=f'TESTQR_{uuid.uuid4().hex[:8]}')
        db.session.add(qr2); db.session.commit()
        r = c.post('/scan_qr', json={'qr_code': qr2.code})
        d = r.get_json()
        print('pasif -> wheel_campaign:', d.get('wheel_campaign'))
        assert d.get('wheel_campaign') is None

        print('\nTÜM TESTLER GEÇTİ')
    finally:
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        if setting: setting.value = old
        db.session.commit()
        # temizlik
        from sqlalchemy import and_
        Transaction.query.filter(and_(
            Transaction.transaction_type == 'wheel_grant',
            Transaction.user_id == user.id,
            Transaction.description.like('%AD-2026-001%')
        )).delete(synchronize_session=False)
        CustomerQR.query.filter(CustomerQR.code.like('TESTQR_%')).delete()
        db.session.commit()
