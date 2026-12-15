# -*- coding: utf-8 -*-
"""Min tutarli kampanya: tutar+adisyon akisi"""
from app import app, db, User, Campaign, CampaignUsage, get_turkey_time
import uuid

with app.app_context():
    branch_id = None
    from app import Branch
    branch = Branch.query.filter_by(is_active=True).first()
    branch_id = branch.id

    user = User.query.filter_by(email='wheeltest@test.local').first()
    camp = Campaign.query.filter(Campaign.is_active == True).first()
    print('campaign:', camp.title if camp else None, '| min:', camp.min_purchase_amount if camp else None)

    old_min = camp.min_purchase_amount
    camp.min_purchase_amount = 100.0
    db.session.commit()

    c = app.test_client()
    with c.session_transaction() as sess:
        sess['branch_id'] = branch_id

    try:
        usage = CampaignUsage(
            campaign_id=camp.id, customer_id=user.id,
            qr_code=f'CAMPAIGN{camp.id}USER{user.id}_{uuid.uuid4().hex[:8]}',
            is_used=False, created_at=get_turkey_time()
        )
        db.session.add(usage); db.session.commit()
        qr = usage.qr_code

        # 1) tutar+adisyon yok -> requires_amount
        r = c.post('/branch/use_campaign_qr', json={'qr_code': qr})
        d = r.get_json()
        print('1) requires_amount:', d.get('requires_amount'), '| min:', d.get('min_purchase_amount'))
        assert d.get('requires_amount') == True

        # 2) tutar var, adisyon yok -> hata
        r = c.post('/branch/use_campaign_qr', json={'qr_code': qr, 'amount': 150})
        d = r.get_json()
        print('2) adisyon yok:', d)
        assert d.get('error') == 'Adisyon numarası gerekli'

        # 3) tutar+adisyon -> basarili, receipt kayitli
        r = c.post('/branch/use_campaign_qr', json={'qr_code': qr, 'amount': 150, 'receipt_no': 'FIS-99'})
        d = r.get_json()
        print('3) success:', d.get('success'))
        db.session.refresh(usage)
        print('   receipt_no:', usage.receipt_no, '| is_used:', usage.is_used)
        assert d.get('success') == True and usage.receipt_no == 'FIS-99'

        print('\nMIN-TUTAR TESTI GECTI')
    finally:
        camp.min_purchase_amount = old_min
        CampaignUsage.query.filter_by(qr_code=qr).delete()
        db.session.commit()
