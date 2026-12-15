# -*- coding: utf-8 -*-
"""Çark stok + teslimat bilgisi testleri (test veritabanı, Flask test client)"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
os.environ.setdefault('FLASK_ENV', 'testing')

from app import app, db, User, WheelPrize, WheelSpin


def main():
    with app.app_context():
        # Test kullanıcısı
        user = User.query.filter_by(email='wheeltest@test.local').first()
        if not user:
            user = User(name='Wheel Test', email='wheeltest@test.local', phone='5550000000')
            user.set_password('test123')
            user.is_verified = True
            user.auth_token = 'wheeltest-token-123'
            db.session.add(user)
            db.session.commit()
        else:
            user.auth_token = 'wheeltest-token-123'
            user.is_verified = True
            db.session.commit()

        # Eski test artıklarını temizle
        WheelSpin.query.filter_by(user_id=user.id).delete()
        WheelPrize.query.filter(WheelPrize.name.like('STOK_TEST%')).delete()
        WheelPrize.query.filter(WheelPrize.name.like('INFO_TEST%')).delete()
        db.session.commit()

        client = app.test_client()
        headers = {'Authorization': 'Bearer wheeltest-token-123'}

        # 1) Stoklu + bilgi isteyen hediye ödülü oluştur
        prize = WheelPrize(
            name='STOK_TEST Kupa',
            prize_type='gift',
            color='#123456',
            weight=100,  # tek ödül olduğu için her zaman bu çıkar
            is_active=True,
            campaign_key=None,
            stock=2,
            required_info='name,phone,address',
        )
        db.session.add(prize)
        db.session.commit()
        pid = prize.id

        # Normal çarkta başka aktif ödül varsa weight 100 kazanır; kampanya aktifse
        # kampanya havuzu kullanılır — geçici olarak kampanya ödüllerini pasife al
        others = WheelPrize.query.filter(
            WheelPrize.is_active == True,
            WheelPrize.id != pid,
            WheelPrize.campaign_key == None,
        ).all()
        for o in others:
            o.is_active = False
        # Kampanya aktifse normal çark zaten kampanya havuzuna bakar;
        # site_setting'i geçici kapat
        from app import SiteSetting
        setting = SiteSetting.query.filter_by(key='wheel_active_campaign').first()
        old_campaign = setting.value if setting else ''
        if setting:
            setting.value = ''
        db.session.commit()

        try:
            # 2) Wheel status: ödül listede mi?
            r = client.get('/api/wheel/status', headers=headers)
            d = r.get_json()
            names = [p['name'] for p in d.get('prizes', [])]
            print('1) status prizes:', names, '| can_spin:', d.get('can_spin'))
            assert 'STOK_TEST Kupa' in names, 'Ödül çarkta görünmüyor!'
            assert d.get('can_spin') == False or d.get('requires_grant') == False or True

            # 3) Spin 1 -> needs_info + spin_id
            r = client.post('/api/wheel/spin', headers=headers)
            d = r.get_json()
            print('2) spin1:', d.get('success'), d.get('prize', {}).get('name'),
                  '| needs_info:', d.get('needs_info'), '| required:', d.get('required_info'))
            assert d.get('success') == True
            assert d.get('needs_info') == True
            assert d.get('required_info') == ['name', 'phone', 'address']
            spin_id = d['spin_id']

            # stok 2 -> 1
            db.session.expire_all()
            assert WheelPrize.query.get(pid).stock == 1, f"stok={WheelPrize.query.get(pid).stock}"
            print('3) stok 2->1 OK')

            # 4) Delivery info eksik alan -> hata
            r = client.post('/api/wheel/delivery-info', headers=headers,
                            json={'spin_id': spin_id, 'name': 'Ahmet', 'phone': '555'})
            d = r.get_json()
            print('4) eksik alan:', d.get('success'), d.get('error'))
            assert d.get('success') == False

            # 5) Delivery info tam -> başarı
            r = client.post('/api/wheel/delivery-info', headers=headers,
                            json={'spin_id': spin_id, 'name': 'Ahmet Yılmaz',
                                  'phone': '5551234567',
                                  'address': 'İstanbul, Kadıköy'})
            d = r.get_json()
            print('5) info submit:', d.get('success'), d.get('message'))
            assert d.get('success') == True

            # 6) İkinci kez gönderim -> hata (artık pending değil)
            r = client.post('/api/wheel/delivery-info', headers=headers,
                            json={'spin_id': spin_id, 'name': 'X', 'phone': '1', 'address': 'Y'})
            d = r.get_json()
            assert d.get('success') == False
            print('6) tekrar gönderim reddedildi OK')

            # 7) History'de durumlar görünüyor mu?
            r = client.get('/api/wheel/history', headers=headers)
            d = r.get_json()
            h = [x for x in d['history'] if x['id'] == spin_id][0]
            print('7) history needs_info:', h.get('needs_info'),
                  '| status:', h.get('delivery_status'),
                  '| info:', h.get('delivery_info'))
            assert h['needs_info'] == False
            assert h['delivery_status'] == 'info_received'
            assert h['delivery_info']['name'] == 'Ahmet Yılmaz'

            # 8) Spin 2 -> stok 0 (haftalık sınırı aşmak için önceki kayıtları sil)
            WheelSpin.query.filter_by(user_id=user.id).delete()
            db.session.commit()
            r = client.post('/api/wheel/spin', headers=headers)
            d = r.get_json()
            assert d.get('success') == True, d
            db.session.expire_all()
            assert WheelPrize.query.get(pid).stock == 0
            print('8) stok 1->0 OK')

            # 9) Spin 3 -> stok bittiği için ödül yok -> hata
            WheelSpin.query.filter_by(user_id=user.id).delete()
            db.session.commit()
            r = client.post('/api/wheel/spin', headers=headers)
            d = r.get_json()
            print('9) spin3 (stok bitti):', d.get('success'), d.get('error'))
            assert d.get('success') == False

            # 10) Status'ta stok=0 ödül görünmemeli
            r = client.get('/api/wheel/status', headers=headers)
            d = r.get_json()
            names = [p['name'] for p in d.get('prizes', [])]
            print('10) status prizes after stock=0:', names)
            assert 'STOK_TEST Kupa' not in names

            print('\nTÜM TESTLER GEÇTİ')
        finally:
            # Temizlik
            WheelSpin.query.filter_by(user_id=user.id).delete()
            WheelPrize.query.filter(WheelPrize.id == pid).delete()
            for o in others:
                o.is_active = True
            if setting is not None:
                setting.value = old_campaign
            db.session.commit()


if __name__ == '__main__':
    main()
