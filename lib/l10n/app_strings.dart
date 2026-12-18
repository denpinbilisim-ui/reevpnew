/// Türkçe anahtar → İngilizce çeviri sözlüğü.
/// tr dilinde veya çeviri bulunamazsa anahtarın kendisi (Türkçe) gösterilir.
class AppStrings {
  static const Map<String, String> en = {
    // Alt menü
    'Ana Sayfa': 'Home',
    'Kampanya': 'Campaign',
    'Ödüller': 'Rewards',
    'Çark': 'Wheel',
    'Şubeler': 'Branches',

    // Ortak
    'Kapat': 'Close',
    'İptal': 'Cancel',
    'Tamam': 'OK',
    'Kaydet': 'Save',
    'Sil': 'Delete',
    'Evet': 'Yes',
    'Hayır': 'No',
    'Yükleniyor': 'Loading',
    'Hata': 'Error',
    'Başarılı': 'Success',

    // QR
    'QR kodum': 'My QR code',
    'QR kodunuz': 'Your QR code',
    'Kasada okutarak puan kazanın': 'Scan at the register to earn points',
    'QR kod oluşturulamadı': 'Could not generate QR code',
    'QR kod oluşturulamadı. Bağlantınızı kontrol edip tekrar deneyin.':
        'Could not generate QR code. Please check your connection and try again.',
    'Lütfen tekrar giriş yapın.': 'Please log in again.',

    // Dil
    'Dil Seçin': 'Select Language',
    'Dil Ayarları': 'Language Settings',
    'Dil güncellendi': 'Language updated',

    // Genel
    'Hata: {error}': 'Error: {error}',

    // Giriş / Kayıt
    'Hoş Geldiniz': 'Welcome',
    'Hesabınıza giriş yaparak devam edin': 'Log in to your account to continue',
    'Giriş Yap': 'Log In',
    'Giriş Yapın': 'Log In',
    'Giriş başarısız. E-posta ve şifrenizi kontrol edin.':
        'Login failed. Please check your email and password.',
    'Hesabınız henüz doğrulanmamış. Doğrulama ekranına yönlendiriliyorsunuz.':
        'Your account is not verified yet. Redirecting you to the verification screen.',
    'E-posta': 'Email',
    'E-posta adresi gerekli': 'Email address is required',
    'Geçerli bir e-posta adresi girin': 'Enter a valid email address',
    'Şifre': 'Password',
    'Şifre gerekli': 'Password is required',
    'Beni Hatırla': 'Remember Me',
    'Şifremi Unuttum': 'Forgot Password',
    'veya': 'or',
    'Hesabınız yok mu? ': "Don't have an account? ",
    'Kayıt Olun': 'Sign Up',
    'Kayıt Ol': 'Sign Up',
    'Hesap Oluşturun': 'Create Account',
    'REEV Points ailesine katılın': 'Join the REEV Points family',
    'Kişisel Bilgiler': 'Personal Information',
    'Ad Soyad': 'Full Name',
    'Ad soyad gerekli': 'Full name is required',
    'Telefon (Opsiyonel)': 'Phone (Optional)',
    'Güvenlik': 'Security',
    'Şifre en az 6 karakter olmalı': 'Password must be at least 6 characters',
    'Kişisel verilerin işlenmesi için onay vermelisiniz.':
        'You must consent to the processing of your personal data.',
    'Kişisel verilerimin işlenmesine ve KVKK kapsamında bilgilendirilmeme onay veriyorum.':
        'I consent to the processing of my personal data and being informed in accordance with data protection laws.',
    'Kayıt başarılı! E-posta adresinize doğrulama kodu gönderildi.':
        'Registration successful! A verification code has been sent to your email.',
    'Kayıt başarısız. Lütfen bilgilerinizi kontrol edin.':
        'Registration failed. Please check your information.',
    'Zaten hesabınız var mı? ': 'Already have an account? ',

    // Şifre sıfırlama
    'Şifre sıfırlama kodu e-posta adresinize gönderildi.':
        'Password reset code has been sent to your email address.',
    'E-posta adresi bulunamadı veya bir hata oluştu.':
        'Email address not found or an error occurred.',
    'E-posta adresinizi girin\nŞifre sıfırlama kodu göndereceğiz':
        'Enter your email address\nWe will send you a password reset code',
    'E-posta Adresi': 'Email Address',
    'Sıfırlama Kodu Gönder': 'Send Reset Code',
    'Giriş Sayfasına Dön': 'Back to Login',
    'Şifre Sıfırlama': 'Password Reset',
    'E-posta adresinize gönderilen kodu girin\nve yeni şifrenizi belirleyin':
        'Enter the code sent to your email address\nand set your new password',
    'Sıfırlama Kodu': 'Reset Code',
    'Sıfırlama kodu gerekli': 'Reset code is required',
    'Sıfırlama kodu 6 haneli olmalı': 'Reset code must be 6 digits',
    'Yeni Şifre': 'New Password',
    'Yeni şifre gerekli': 'New password is required',
    'Yeni Şifre (Tekrar)': 'New Password (Confirm)',
    'Şifre tekrarı gerekli': 'Password confirmation is required',
    'Şifreler eşleşmiyor': 'Passwords do not match',
    'Şifreyi Sıfırla': 'Reset Password',
    'Şifreniz başarıyla sıfırlandı! Giriş yapabilirsiniz.':
        'Your password has been reset successfully! You can log in.',
    'Sıfırlama kodu hatalı veya süresi dolmuş.':
        'Reset code is incorrect or has expired.',
    'Sıfırlama kodu tekrar gönderildi.': 'Reset code has been resent.',

    // E-posta doğrulama
    'E-posta Doğrulama': 'Email Verification',
    'E-posta adresinize gönderilen\ndoğrulama kodunu girin':
        'Enter the verification code\nsent to your email address',
    'Doğrulama Kodu': 'Verification Code',
    'Doğrulama kodu gerekli': 'Verification code is required',
    'Doğrulama kodu 6 haneli olmalı': 'Verification code must be 6 digits',
    'Doğrula': 'Verify',
    'E-posta doğrulandı! Giriş yapabilirsiniz.':
        'Email verified! You can log in.',
    'Doğrulama kodu hatalı. Lütfen tekrar deneyin.':
        'Verification code is incorrect. Please try again.',
    'Doğrulama kodu tekrar gönderildi.': 'Verification code has been resent.',
    'Kod gönderilemedi. Lütfen tekrar deneyin.':
        'Code could not be sent. Please try again.',

    // Splash
    'Sadakat Programı': 'Loyalty Program',

    // Şubeler
    'Şubelerimiz': 'Our Branches',
    'Şube bilgisi bulunamadı': 'No branch information found',
    'Şube Adı': 'Branch Name',
    'Şubeler yüklenirken hata: {error}': 'Error loading branches: {error}',
    'Açık': 'Open',
    'Kapalı': 'Closed',
    'Yol Tarifi': 'Directions',
    'Ara': 'Call',
    'Yol tarifi: {address}': 'Directions: {address}',
    'Aranıyor: {phone}': 'Calling: {phone}',

    // Ürün onayları
    'Ürün Onayları': 'Product Approvals',
    'Ürün Onayı': 'Product Approval',
    'Onay bekleyen ürün bulunmuyor': 'No products pending approval',
    'Bekleyen ürünler yüklenirken hata: {error}':
        'Error loading pending products: {error}',
    'Talep Tarihi: {date}': 'Request Date: {date}',
    'Onay Bekliyor': 'Pending Approval',
    'Onaylandı': 'Approved',
    'Reddedildi': 'Rejected',
    'Bilinmiyor': 'Unknown',
    'Onayla': 'Approve',
    'Onaylama işlemi başarısız': 'Approval failed',
    'Ürün başarıyla onaylandı!': 'Product approved successfully!',
    'Ürün Onaylandı!': 'Product Approved!',
    '{name} ürünü başarıyla onaylandı.': '{name} has been approved successfully.',
    'Düşülen Puan': 'Points Deducted',

    // Anket
    'Anket gönderilirken hata oluştu': 'An error occurred while submitting the survey',
    'Anket gönderilirken hata: {error}': 'Error submitting survey: {error}',
    'Teşekkür Ederiz!': 'Thank You!',
    'Anket yanıtlarınız başarıyla kaydedildi. Görüşleriniz bizim için çok değerli.':
        'Your survey responses have been saved successfully. Your feedback is very valuable to us.',
    'Soru {current} / {total}': 'Question {current} / {total}',
    'Önceki': 'Previous',
    'Sonraki': 'Next',
    'Gönder': 'Submit',
    'Gönderiliyor...': 'Submitting...',
    'Desteklenmeyen soru tipi': 'Unsupported question type',
    '1-5 arasında puanlayın:': 'Rate between 1-5:',
    'Cevabınızı buraya yazın...': 'Write your answer here...',

    // Puan kullan / ürün talebi
    'Puan Kullan': 'Redeem Points',
    'Ürünler yüklenirken hata: {error}': 'Error loading products: {error}',
    'Yetersiz puan!': 'Insufficient points!',
    'Ürün Talebi': 'Product Request',
    'Ürün Talebi Oluşturuldu!': 'Product Request Created!',
    'Ürün talebi başarıyla oluşturuldu!': 'Product request created successfully!',
    'Ürün talebi oluşturulamadı': 'Could not create product request',
    'Talep Oluştur': 'Create Request',
    'Tümü': 'All',
    'Ürün bulunmuyor': 'No products found',
    'Ürün Resmi': 'Product Image',
    'QR Kod': 'QR Code',
    'Onay Kodu': 'Confirmation Code',
    'Bu QR kodu veya 6 haneli kodu şubede gösterin':
        'Show this QR code or 6-digit code at the branch',
    '{name} ürünü için {points} puan karşılığında talep oluşturmak istediğinizden emin misiniz?\n\n'
            'Talep onaylandığında puanlarınız düşülecektir.':
        'Are you sure you want to create a request for {name} for {points} points?\n\n'
            'Your points will be deducted when the request is approved.',
    '{name} için talebiniz oluşturuldu. Şubede bu QR kodu göstererek ürününüzü alabilirsiniz.':
        'Your request for {name} has been created. You can collect your product at the branch by showing this QR code.',

    // Kampanyalar
    'Kampanyalar': 'Campaigns',
    'Size özel fırsatlar ve ödüller': 'Special offers and rewards for you',
    'Aktif kampanya bulunmuyor': 'No active campaigns',
    'Yeni fırsatlar için tekrar kontrol edin': 'Check back for new opportunities',
    'Kampanyalar yüklenirken hata: {error}': 'Error loading campaigns: {error}',
    'QR Kodunuz': 'Your QR Code',
    'Kampanya QR Kodunuz': 'Your Campaign QR Code',
    'Bu QR kodu şubede okutarak puan kazanabilirsiniz.':
        'You can earn points by scanning this QR code at the branch.',
    'Bu QR kodu şubede okutarak kampanyadan yararlanabilirsiniz.':
        'You can benefit from the campaign by scanning this QR code at the branch.',
    'Ürün Seçin': 'Select Product',
    'QR Oluştur': 'Generate QR',
    'Ücretsiz': 'Free',
    'Ücretsiz {name}': 'Free {name}',
    '{points} puan - {discount}': '{points} pts - {discount}',
    '{count} ürün': '{count} products',
    '{amount} TL ve üzeri alışverişte': 'On purchases of {amount} TL and over',
    'QR Kod Oluştur': 'Create QR Code',

    // Çark
    'Şans Çarkı': 'Lucky Wheel',
    'Şu anda çark için ödül tanımlı değil': 'No prizes are currently defined for the wheel',
    'Çark durumu yüklenemedi: {error}': 'Could not load wheel status: {error}',
    'Çark çevrilemedi': 'Could not spin the wheel',
    'Çark çevrilemedi: {error}': 'Could not spin the wheel: {error}',
    'Tebrikler!': 'Congratulations!',
    '{points} puan hesabınıza eklendi!': '{points} points have been added to your account!',
    '{points} puan hesabınıza eklendi.': '{points} points have been added to your account.',
    'Hediye': 'Gift',
    'Ürün': 'Product',
    'Ürün ödülü': 'Product prize',
    'Kazandığınız ürün: {name}': 'Your won product: {name}',
    'Onay Kodu: {code}': 'Confirmation Code: {code}',
    'Bu QR kodunu şubede göstererek ürününüzü alabilirsiniz.':
        'You can collect your product at the branch by showing this QR code.',
    'Hediyeniz tarafınıza ulaştırılacaktır.': 'Your gift will be delivered to you.',
    'Hediyeniz kargolanacak. Teslimat için iletişim bilgilerinizi girmelisiniz.':
        'Your gift will be shipped. You must enter your contact information for delivery.',
    'Hediyeniz kargolanacak. Teslimat için iletişim bilgilerinizi girin.':
        'Your gift will be shipped. Enter your contact information for delivery.',
    'Bilgileri Gir': 'Enter Information',
    'Vazgeç': 'Cancel',
    'Teslimat Bilgileri': 'Delivery Information',
    'Hediyenizin size ulaşması için bilgilerinizi girin.':
        'Enter your information so your gift can reach you.',
    'Telefon': 'Phone',
    'Adres': 'Address',
    'Not (opsiyonel)': 'Note (optional)',
    '{field} alanı zorunludur': '{field} is required',
    'Bilgileriniz alındı': 'Your information has been received',
    'Gönderilemedi': 'Could not send',
    '{name} Kampanyası': '{name} Campaign',
    '{threshold} TL ve üzeri alışverişlerde 1 çark hakkı':
        '1 wheel spin on purchases of {threshold} TL and over',
    'Çark hakkınız: {count}': 'Your wheel spins: {count}',
    'Çark çevirmek için {threshold} TL ve üzeri alışveriş yapmalısınız.':
        'You must make a purchase of {threshold} TL and over to spin the wheel.',
    'Bu hafta çarkı çevirdiniz': 'You spun the wheel this week',
    'Tekrar çevirme: {date}': 'Next spin: {date}',
    'Son ödülünüz: {name}': 'Your last prize: {name}',
    'Çarkı Çevir': 'Spin the Wheel',
    'Tekrar Pazartesi': 'Again on Monday',
    'Alışverişle Hak Kazan': 'Earn a Spin by Shopping',
    '{points} puan': '{points} pts',
    'Geçmiş Kazanımlarım': 'My Past Wins',
    'Henüz çark kazanımınız yok': 'You have no wheel wins yet',
    '{type} - {date}': '{type} - {date}',
    '{points} puan - {date}': '{points} pts - {date}',
    'Bilgi Gerekli': 'Info Required',
    'Gönderildi': 'Shipped',
    'Teslim Edildi': 'Delivered',
    'Bekliyor': 'Pending',
    'Bilgileriniz alındı, hediyeniz gönderildi.':
        'Your information has been received, your gift has been shipped.',
    'Bilgileriniz alındı, hediyeniz hazırlanıyor.':
        'Your information has been received, your gift is being prepared.',
    'Ürün: {name}': 'Product: {name}',
    'Bu ödül teslim edildi.': 'This prize has been delivered.',
    'Hediyeniz gönderildi.': 'Your gift has been shipped.',
    // Profil
    'Profil': 'Profile',
    'Kullanıcı': 'User',
    'İşlem Geçmişi': 'Transaction History',
    'Mesajlar': 'Messages',
    'Şifre Değiştir': 'Change Password',
    'Bildirim Ayarları': 'Notification Settings',
    'Yardım': 'Help',
    'Hakkında': 'About',
    'Hesabımı Sil': 'Delete My Account',
    'Çıkış Yap': 'Log Out',
    'Son işlemleriniz:': 'Your recent transactions:',
    'Henüz işlem geçmişiniz bulunmuyor.':
        'You have no transaction history yet.',
    'İşlem geçmişi yüklenemedi': 'Could not load transaction history',
    'İşlem geçmişi yüklenirken hata: {error}':
        'Error loading transaction history: {error}',
    'Bilinmeyen İşlem': 'Unknown Transaction',
    '{points} Puan': '{points} Points',
    'Sistem mesajlarınız:': 'Your system messages:',
    'Henüz mesajınız bulunmuyor.': 'You have no messages yet.',
    'Mesajlar yüklenemedi': 'Could not load messages',
    'Mesajlar yüklenirken hata: {error}':
        'Error loading messages: {error}',
    'Başlık Yok': 'No Title',
    'Sistem': 'System',
    'Gönderen: {name}': 'Sender: {name}',
    'Push Bildirimleri': 'Push Notifications',
    'Uygulama bildirimleri': 'App notifications',
    'Push bildirimleri açıldı': 'Push notifications enabled',
    'Push bildirimleri kapatıldı': 'Push notifications disabled',
    'E-posta Bildirimleri': 'Email Notifications',
    'Kampanya ve duyuru e-postaları': 'Campaign and announcement emails',
    'E-posta bildirimleri açıldı': 'Email notifications enabled',
    'E-posta bildirimleri kapatıldı': 'Email notifications disabled',
    'SMS Bildirimleri': 'SMS Notifications',
    'Önemli bilgilendirme SMS\'leri': 'Important information SMS messages',
    'SMS bildirimleri açıldı': 'SMS notifications enabled',
    'SMS bildirimleri kapatıldı': 'SMS notifications disabled',
    'Sık Sorulan Sorular': 'Frequently Asked Questions',
    'Nasıl puan kazanırım?': 'How do I earn points?',
    'Şubelerimizde QR kod okutarak puan kazanabilirsiniz. Her QR kod okutma için 1 puan kazanırsınız.':
        'You can earn points by scanning QR codes at our branches. You earn 1 point for each QR scan.',
    'Puanlarımı nasıl kullanırım?': 'How do I use my points?',
    'Puan Kullan sekmesinden ürünleri görüntüleyebilir ve puanlarınızla ürün talep edebilirsiniz.':
        'You can view products in the Redeem Points tab and request products with your points.',
    'Kampanyalar nasıl çalışır?': 'How do campaigns work?',
    'Kampanyalar sekmesinden aktif kampanyaları görüntüleyebilir ve kampanya QR kodları oluşturabilirsiniz.':
        'You can view active campaigns in the Campaigns tab and generate campaign QR codes.',
    'Şubeleriniz nerede?': 'Where are your branches?',
    'Şubelerimiz sekmesinden tüm şube lokasyonlarını ve iletişim bilgilerini görüntüleyebilirsiniz.':
        'You can view all branch locations and contact information in the Our Branches tab.',
    'İletişim': 'Contact',
    'Versiyon: {version}': 'Version: {version}',
    'REEV Coffee sadakat programı mobil uygulaması':
        'REEV Coffee loyalty program mobile app',
    'Mevcut Şifre': 'Current Password',
    'Mevcut şifrenizi girin': 'Enter your current password',
    'Yeni şifrenizi girin': 'Enter your new password',
    'Şifre en az 6 karakter olmalıdır': 'Password must be at least 6 characters',
    'Yeni şifrenizi tekrar girin': 'Re-enter your new password',
    'Değiştir': 'Change',
    'Şifreniz başarıyla değiştirildi':
        'Your password has been changed successfully',
    'Şifre değiştirilemedi': 'Could not change password',
    'Şifre değiştirirken hata: {error}':
        'Error changing password: {error}',
    'Hesabınızı sildiğinizde puanlarınız, işlem geçmişiniz ve tüm kişisel verileriniz kalıcı olarak silinir. Bu işlem geri alınamaz.':
        'When you delete your account, your points, transaction history and all personal data will be permanently deleted. This action cannot be undone.',
    'Şifreniz': 'Your Password',
    'Onaylamak için şifrenizi girin': 'Enter your password to confirm',
    'Hesabımı Kalıcı Olarak Sil': 'Permanently Delete My Account',
    'Hesabınız başarıyla silindi': 'Your account has been deleted successfully',
    'Hesap silinemedi': 'Could not delete account',
    'Hesap silinirken hata: {error}':
        'Error deleting account: {error}',
    'Hesabınızdan çıkış yapmak istediğinizden emin misiniz?':
        'Are you sure you want to log out of your account?',
    // Ana sayfa
    'Merhaba,': 'Hello,',
    'Puan bakiyeniz': 'Your points balance',
    'Bu ay kazanılan': 'Earned this month',
    '+{points} puan': '+{points} pts',
    'Toplam işlem': 'Total transactions',
    'Senin için': 'For You',
    'En çok ziyaret': 'Most visited',
    'Bilinmeyen Şube': 'Unknown Branch',
    '{count} ziyaret': '{count} visits',
    'Önerilen': 'Recommended',
    'En sevilen ürün': 'Favorite product',
    'Bilinmeyen Ürün': 'Unknown Product',
    'Size özel · {points} puan': 'Personalized · {points} pts',
    '{count} kez · {points} puan': '{count} times · {points} pts',
    'Anketler': 'Surveys',
    'Deneyimini değerlendir': 'Rate your experience',
    '{count} aktif anket': '{count} active surveys',
    'Şu anda aktif anket yok': 'No active surveys right now',
    'İçeceğini puanla': 'Rate your drink',
    'Yenile': 'Refresh',
    'Favori Ürünlerimiz': 'Our Favorite Products',
    'Yükleniyor...': 'Loading...',
    'Henüz puanlanacak ürün yok.': 'No products to rate yet.',
    'Puanla': 'Rate',
    'Bilgiler yüklenemedi': 'Could not load information',
    'İnternet bağlantınızı kontrol edip tekrar deneyin.':
        'Check your internet connection and try again.',
    'Tekrar dene': 'Try again',
    'Anket': 'Survey',
    'Görüşlerinizi paylaşın': 'Share your feedback',
    'Başla': 'Start',
    'Ürünü Puanla': 'Rate Product',
    'Satın alma: {date}': 'Purchased: {date}',
    'Yorumunuz (isteğe bağlı)': 'Your comment (optional)',
    'Puanınız başarıyla kaydedildi!':
        'Your rating has been saved successfully!',
    'Puanlama başarısız': 'Rating failed',
    'Puanınız kaydedilemedi. Lütfen tekrar deneyin.':
        'Your rating could not be saved. Please try again.',
    'Bildirimler': 'Notifications',
    'Henüz bildirim yok': 'No notifications yet',
    'Siteye Git': 'Go to Website',
    'İncele': 'View',
    'Bilgiler güncellenemedi. Bağlantınızı kontrol edip tekrar deneyin.':
        'Information could not be updated. Check your connection and try again.',
    'Oturum süresi dolmuş. Lütfen tekrar giriş yapın.':
        'Your session has expired. Please log in again.',
    'Bizden Haberler': 'News',
    '%{percent} indirim': '{percent}% off',
    'Kodu Tekrar Gönder': 'Resend Code',
    '{name} ürününü onaylamak istediğinizden emin misiniz?\n\n'
            'Bu işlem sonucunda {points} puan hesabınızdan düşülecektir.':
        'Are you sure you want to approve {name}?\n\n'
            '{points} points will be deducted from your account.',
    'Adres bilgisi bulunamadı': 'Address not found',
    'Harita açılamadı': 'Could not open map',

    // Mağaza
    'Mağaza': 'Shop',
    'Sepetim': 'My Cart',
    'Siparişlerim': 'My Orders',
    'Sepete Ekle': 'Add to Cart',
    'Sepete Git ({count})': 'View Cart ({count})',
    'Tükendi': 'Sold Out',
    'Bu üründen daha fazla eklenemiyor': 'You cannot add more of this item',
    'Ürünler yüklenemedi': 'Could not load products',
    'Şu anda satışta ürün yok': 'No products on sale right now',
    'Tekrar Dene': 'Try Again',
    'Sepetiniz boş': 'Your cart is empty',
    'Kargo': 'Shipping',
    'Toplam': 'Total',
    'Siparişi Tamamla': 'Checkout',
    'İl': 'City',
    'İlçe': 'District',
    'Açık Adres': 'Full Address',
    'Sipariş Notu (isteğe bağlı)': 'Order Note (optional)',
    'Bu alan zorunludur': 'This field is required',
    'Geçerli bir telefon numarası girin': 'Enter a valid phone number',
    'Lütfen açık adresinizi girin': 'Please enter your full address',
    'Güvenli Ödemeye Geç': 'Proceed to Secure Payment',
    'Güvenli Ödeme': 'Secure Payment',
    'Siparişiniz Alındı': 'Order Received',
    'Ödemeniz onaylandı. Siparişinizin durumunu Siparişlerim bölümünden takip edebilirsiniz.':
        'Your payment is confirmed. You can track your order under My Orders.',
    'Ödemeniz işleniyor. Onaylandığında siparişiniz Siparişlerim bölümünde görünecek.':
        'Your payment is being processed. Your order will appear under My Orders once confirmed.',
    'Ödeme tamamlanmadı. Kartınızdan çekim yapılmadı, tekrar deneyebilirsiniz.':
        'Payment was not completed. Your card was not charged; you can try again.',
    'Sipariş oluşturulamadı: {error}': 'Could not create order: {error}',
    'Siparişler yüklenemedi': 'Could not load orders',
    'Henüz siparişiniz yok': 'You have no orders yet',
    'Sipariş #{id}': 'Order #{id}',
    'Kargo takip numarası kopyalandı': 'Tracking number copied',
    'Ödendi': 'Paid',
    'Hazırlanıyor': 'Preparing',
    'Kargoya Verildi': 'Shipped',
    'İptal Edildi': 'Cancelled',
    'Mesafeli Satış Sözleşmesi': 'Distance Sales Contract',
    'Mesafeli satış sözleşmesini okudum ve kabul ediyorum': 'I have read and accept the distance sales contract',
    'İptal ve İade Koşulları': 'Cancellation and Refund Policy',
    'İptal ve iade koşullarını okudum ve kabul ediyorum': 'I have read and accept the cancellation and refund policy',
    'Lütfen tüm sözleşmeleri okuyup onaylayın': 'Please read and accept all contracts',
    'Fatura istiyorum': 'I want an invoice',
    'Kurumsal fatura bilgilerinizi girin': 'Enter your corporate invoice details',
    'Firma Ünvanı': 'Company Name',
    'Vergi Dairesi': 'Tax Office',
    'Vergi Numarası': 'Tax Number',
    'Vergi Kimlik Numarası': 'Tax ID Number',
    'TC Kimlik No': 'Turkish ID Number',
    '11 haneli TC Kimlik No': '11-digit Turkish ID Number',
    'Geçerli bir TC Kimlik No girin': 'Enter a valid Turkish ID number',
    'Teslimat Bölgesi': 'Delivery Region',
    'İl seçin...': 'Select city...',
    'İlçe seçin...': 'Select district...',
    'Mahalle seçin...': 'Select neighborhood...',
    'Mahalle': 'Neighborhood',
    'Cadde / Sokak / Bina-Daire No': 'Street / Avenue / Building-Apt No',
    'Örn: Atatürk Cad. No:12 D:5': 'e.g. 12 Main St. Apt 5',
    'Fatura bilgilerimi eklemek istiyorum': 'I want to add my invoice details',
    've': 'and',
    "'nı okudum, kabul ediyorum.": ' — I have read and accept them.',
    'Destek': 'Support',
    'Destek Talebi': 'Support Request',
    'Konu': 'Subject',
    'Mesajınız': 'Your message',
    'Sorununuzu veya talebinizi kısaca açıklayın. Ekibimiz en kısa sürede size dönüş yapacaktır.':
        'Briefly describe your issue or request. Our team will get back to you shortly.',
    'Lütfen mesajınızı biraz daha detaylı yazın': 'Please describe your message in more detail',
    'Destek talebiniz alındı. En kısa sürede dönüş yapılacaktır.':
        'Your support request has been received. We will get back to you soon.',
    'Destek talebi gönderilemedi: {error}': 'Could not send support request: {error}',
    'Geçmiş Taleplerim': 'My Requests',
    'Henüz destek talebiniz yok.': 'You have no support requests yet.',
    'İletildi': 'Sent',
    'Okundu': 'Read',
    'Destek Yanıtı': 'Support Reply',
    // __APPEND__
  };
}
