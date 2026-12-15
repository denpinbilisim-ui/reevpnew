# REEV Points

Tek repoda Flask backend + admin panel (`app.py`, `templates/`) ve Flutter mobil uygulama (`lib/`).

## Doğrulama

- Flutter: `flutter analyze lib` (`firebase_options.dart` hataları ve birkaç unused import uyarısı eskiden beri var, yok sayılır).
- Backend: `python _tmp_shop_test.py` gibi `_tmp_*_test.py` betikleri. `.env` içindeki `DATABASE_URL` gerçek PostgreSQL'i gösterir;
  yeni testlerde `app` import edilmeden önce `DATABASE_URL` geçici bir sqlite dosyasına ayarlanmalı (`_tmp_shop_test.py` örneği).
- Kabuk PowerShell'dir (`&&` yok, `git` PATH'te değil).

## Kalıplar

- Yeni tablolar `db.create_all()` ile açılışta oluşur; mevcut tabloya kolon eklemek için `migrate_*.py` betiği gerekir.
- Mobil metinler Türkçe anahtarla yazılır (`context.t('...')`), İngilizcesi `lib/l10n/app_strings.dart` içine eklenir (anahtarlar tekil olmalı).
- `ApiService.post` üst düzey string değerlerdeki Türkçe karakterleri ASCII'ye çevirir; korunması gereken metinler iç içe map olarak gönderilir.
- Mağaza/PayTR: ayarlar `.env` içinde `PAYTR_MERCHANT_ID`, `PAYTR_MERCHANT_KEY`, `PAYTR_MERCHANT_SALT`, `PAYTR_TEST_MODE`; bildirim adresi `/paytr/callback`.
