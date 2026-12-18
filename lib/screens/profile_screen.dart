import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/qr_fab.dart';
import '../utils/app_constants.dart';
import '../widgets/custom_button.dart';
import 'support_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Map<String, dynamic>> _transactionHistory = [];
  List<Map<String, dynamic>> _messages = [];
  
  // Şifre değiştirme form kontrolleri
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _changePasswordFormKey = GlobalKey<FormState>();
  bool _isChangingPassword = false;

  // Hesap silme form kontrolleri
  final _deleteAccountPasswordController = TextEditingController();
  final _deleteAccountFormKey = GlobalKey<FormState>();
  bool _isDeletingAccount = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _deleteAccountPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactionHistory() async {
    
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      if (!authService.isAuthenticated || authService.user == null) {
        throw Exception('Kullanıcı girişi gerekli');
      }
      
      final userId = authService.user!['id'];
      if (userId == null) {
        throw Exception('Kullanıcı bilgisi eksik');
      }
      
      print('İşlem geçmişi yükleniyor - User ID: $userId');
      
      final response = await apiService.getTransactionHistory(
        userId: userId.toString(),
        headers: authService.getAuthHeaders(),
      );
      
      print('API Response: $response');
      
      if (response['success'] == true && mounted) {
        final transactions = List<Map<String, dynamic>>.from(
          response['transactions'] ?? []
        );
        print('İşlem sayısı: ${transactions.length}');
        
        setState(() {
          _transactionHistory = transactions;
        });
        
        if (transactions.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LocaleService.translate(
                  'Henüz işlem geçmişiniz bulunmuyor.')),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else if (mounted) {
        final errorMessage = response['error'] ??
            LocaleService.translate('İşlem geçmişi yüklenemedi');
        print('API Error: $errorMessage');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Transaction history error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'İşlem geçmişi yüklenirken hata: {error}', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Transaction loading completed
    }
  }

  Future<void> _loadMessages() async {
    
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      if (!authService.isAuthenticated || authService.user == null) {
        throw Exception('Kullanıcı girişi gerekli');
      }
      
      final userId = authService.user!['id'];
      if (userId == null) {
        throw Exception('Kullanıcı bilgisi eksik');
      }
      
      print('Mesajlar yükleniyor - User ID: $userId');
      
      final response = await apiService.get(
        '${AppConstants.messagesEndpoint}?user_id=$userId',
        headers: authService.getAuthHeaders(),
      );
      
      print('Messages API Response: $response');
      
      if (response['success'] == true && mounted) {
        final messages = List<Map<String, dynamic>>.from(
          response['messages'] ?? []
        );
        print('Mesaj sayısı: ${messages.length}');
        
        setState(() {
          _messages = messages;
        });
        
        if (messages.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LocaleService.translate(
                  'Henüz mesajınız bulunmuyor.')),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } else if (mounted) {
        final errorMessage = response['error'] ??
            LocaleService.translate('Mesajlar yüklenemedi');
        print('Messages API Error: $errorMessage');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Messages error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Mesajlar yüklenirken hata: {error}', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Messages loading completed
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final user = authService.user;

    return Scaffold(
      body: Container(
        decoration: AppTheme.backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pushReplacementNamed('/dashboard'),
                      icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.t('Profil'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  child: Column(
                    children: [
                      // Profile Card
                      Container(
                        decoration: AppTheme.cardDecoration,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Avatar
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(40),
                              ),
                              child: const Icon(
                                Icons.person,
                                size: 40,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            
                            const SizedBox(height: 16),
                            
                            Text(
                              user?['name'] ?? context.t('Kullanıcı'),
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            const SizedBox(height: 8),
                            
                            Text(
                              user?['email'] ?? '',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 20),
                      
                      // Menu Items
                      _buildMenuItem(
                        icon: Icons.history,
                        title: 'İşlem Geçmişi',
                        onTap: () {
                          _showTransactionHistory();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.message,
                        title: 'Mesajlar',
                        onTap: () {
                          _showMessages();
                        },
                      ),

                      _buildMenuItem(
                        icon: Icons.support_agent,
                        title: 'Destek',
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SupportScreen(),
                            ),
                          );
                        },
                      ),

                      _buildMenuItem(
                        icon: Icons.lock,
                        title: 'Şifre Değiştir',
                        onTap: () {
                          _showChangePasswordDialog();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.language,
                        title: 'Dil Ayarları',
                        onTap: () {
                          _showLanguageDialog();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.notifications,
                        title: 'Bildirim Ayarları',
                        onTap: () {
                          _showNotificationSettings();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.help,
                        title: 'Yardım',
                        onTap: () {
                          _showHelp();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.info,
                        title: 'Hakkında',
                        onTap: () {
                          _showAboutDialog();
                        },
                      ),
                      
                      _buildMenuItem(
                        icon: Icons.delete_forever,
                        title: 'Hesabımı Sil',
                        onTap: () {
                          _showDeleteAccountDialog();
                        },
                      ),
                      
                      const SizedBox(height: 30),
                      
                      // Logout Button
                      CustomButton(
                        text: context.t('Çıkış Yap'),
                        onPressed: () => _showLogoutDialog(),
                        icon: Icons.logout,
                        backgroundColor: Colors.white,
                        textColor: Colors.black87,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: const QrFab(),
      bottomNavigationBar: const AppBottomNav(),
    );
  }

  void _showTransactionHistory() async {
    // Önce veriyi yükle, sonra dialog'u göster
    await _loadTransactionHistory();
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('İşlem Geçmişi')),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              Text(context.t('Son işlemleriniz:')),
              const SizedBox(height: 16),
              Expanded(
                child: _transactionHistory.isEmpty
                  ? Center(
                      child: Text(
                        context.t('Henüz işlem geçmişiniz bulunmuyor.'),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _transactionHistory.length,
                      itemBuilder: (context, index) {
                        final transaction = _transactionHistory[index];
                        return _buildTransactionItemFromData(transaction);
                      },
                    ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('Kapat')),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionItemFromData(Map<String, dynamic> transaction) {
    final String transactionType = transaction['transaction_type'] ??
        LocaleService.translate('Bilinmeyen İşlem');
    final int points = transaction['points'] ?? 0;
    final String date = transaction['created_at'] ?? '';
    final String description = transaction['description'] ?? transactionType;
    
    // Tarihi formatla
    String formattedDate = date;
    try {
      final DateTime parsedDate = DateTime.parse(date);
      formattedDate = '${parsedDate.day.toString().padLeft(2, '0')}.${parsedDate.month.toString().padLeft(2, '0')}.${parsedDate.year}';
    } catch (e) {
      // Tarih parse edilemezse orijinal değeri kullan
    }
    
    final String pointsText = context.t('{points} Puan',
        {'points': '${points > 0 ? '+' : ''}$points'});
    final bool isPositive = points > 0;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(formattedDate, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          Text(
            pointsText,
            style: TextStyle(
              color: isPositive ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }


  void _showMessages() async {
    // Önce mesajları yükle, sonra dialog'u göster
    await _loadMessages();
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('Mesajlar')),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: Column(
            children: [
              Text(context.t('Sistem mesajlarınız:')),
              const SizedBox(height: 16),
              Expanded(
                child: _messages.isEmpty
                  ? Center(
                      child: Text(
                        context.t('Henüz mesajınız bulunmuyor.'),
                        style: const TextStyle(color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        return _buildMessageItemFromData(message);
                      },
                    ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('Kapat')),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageItemFromData(Map<String, dynamic> message) {
    final String title = message['title'] ?? LocaleService.translate('Başlık Yok');
    final String content = message['content'] ?? '';
    final String date = message['created_at'] ?? '';
    final bool isRead = message['is_read'] ?? false;
    final bool isAdminMessage = message['is_admin_message'] ?? false;
    final String senderName =
        message['sender_name'] ?? LocaleService.translate('Sistem');
    
    // Tarihi formatla
    String formattedDate = date;
    try {
      final DateTime parsedDate = DateTime.parse(date);
      formattedDate = '${parsedDate.day.toString().padLeft(2, '0')}.${parsedDate.month.toString().padLeft(2, '0')}.${parsedDate.year}';
    } catch (e) {
      // Tarih parse edilemezse orijinal değeri kullan
    }
    
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isRead ? Colors.grey[50] : Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isRead ? Colors.grey[300]! : Colors.blue[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title, 
                  style: TextStyle(
                    fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                    color: isRead ? Colors.grey[700] : Colors.black,
                  ),
                ),
              ),
              Text(
                formattedDate, 
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            content, 
            style: TextStyle(
              fontSize: 14,
              color: isRead ? Colors.grey[600] : Colors.black87,
            ),
          ),
          if (isAdminMessage) ...[
            const SizedBox(height: 4),
            Text(
              context.t('Gönderen: {name}', {'name': senderName}),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showNotificationSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('Bildirim Ayarları')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: Text(context.t('Push Bildirimleri')),
              subtitle: Text(context.t('Uygulama bildirimleri')),
              value: true,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(LocaleService.translate(value
                          ? 'Push bildirimleri açıldı'
                          : 'Push bildirimleri kapatıldı'))),
                );
              },
            ),
            SwitchListTile(
              title: Text(context.t('E-posta Bildirimleri')),
              subtitle: Text(context.t('Kampanya ve duyuru e-postaları')),
              value: false,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(LocaleService.translate(value
                          ? 'E-posta bildirimleri açıldı'
                          : 'E-posta bildirimleri kapatıldı'))),
                );
              },
            ),
            SwitchListTile(
              title: Text(context.t('SMS Bildirimleri')),
              subtitle: Text(context.t('Önemli bilgilendirme SMS\'leri')),
              value: true,
              onChanged: (value) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(LocaleService.translate(value
                          ? 'SMS bildirimleri açıldı'
                          : 'SMS bildirimleri kapatıldı'))),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('Kapat')),
          ),
        ],
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('Yardım')),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.t('Sık Sorulan Sorular'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 16),
                _buildHelpItem(
                  context.t('Nasıl puan kazanırım?'),
                  context.t('Şubelerimizde QR kod okutarak puan kazanabilirsiniz. Her QR kod okutma için 1 puan kazanırsınız.'),
                ),
                _buildHelpItem(
                  context.t('Puanlarımı nasıl kullanırım?'),
                  context.t('Puan Kullan sekmesinden ürünleri görüntüleyebilir ve puanlarınızla ürün talep edebilirsiniz.'),
                ),
                _buildHelpItem(
                  context.t('Kampanyalar nasıl çalışır?'),
                  context.t('Kampanyalar sekmesinden aktif kampanyaları görüntüleyebilir ve kampanya QR kodları oluşturabilirsiniz.'),
                ),
                _buildHelpItem(
                  context.t('Şubeleriniz nerede?'),
                  context.t('Şubelerimiz sekmesinden tüm şube lokasyonlarını ve iletişim bilgilerini görüntüleyebilirsiniz.'),
                ),
                const SizedBox(height: 16),
                Text(
                  context.t('İletişim'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text('E-posta: info@reevcoffee.com'),
                const Text('Telefon: +90 (0850) 304 07 07'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('Kapat')),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            answer,
            style: const TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration,
      child: ListTile(
        leading: Icon(
          icon,
          color: AppTheme.primaryColor,
        ),
        title: Text(
          context.t(title),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Colors.black87,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: Colors.black54,
          size: 16,
        ),
        onTap: onTap,
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(dialogContext.t('Dil Seçin')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLanguageOption('🇹🇷', 'Türkçe', 'tr'),
            _buildLanguageOption('🇺🇸', 'English', 'en'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.t('İptal')),
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption(String flag, String name, String code) {
    return ListTile(
      leading: Text(flag, style: const TextStyle(fontSize: 24)),
      title: Text(name),
      onTap: () {
        Navigator.of(context).pop();
        Provider.of<LocaleService>(context, listen: false).setLocale(code);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LocaleService.translate('Dil güncellendi'))),
        );
      },
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('REEV Points'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.t('Versiyon: {version}', {'version': '1.4.0'})),
            const SizedBox(height: 8),
            Text(context.t('REEV Coffee sadakat programı mobil uygulaması')),
            const SizedBox(height: 16),
            const Text('© 2022 REEV Coffee'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('Tamam')),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    // Form alanlarını temizle
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('Şifre Değiştir')),
        content: Form(
          key: _changePasswordFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _currentPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.t('Mevcut Şifre'),
                  prefixIcon: const Icon(Icons.lock_outline),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return LocaleService.translate('Mevcut şifrenizi girin');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.t('Yeni Şifre'),
                  prefixIcon: const Icon(Icons.lock),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return LocaleService.translate('Yeni şifrenizi girin');
                  }
                  if (value.length < 6) {
                    return LocaleService.translate(
                        'Şifre en az 6 karakter olmalıdır');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: context.t('Yeni Şifre (Tekrar)'),
                  prefixIcon: const Icon(Icons.lock),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return LocaleService.translate(
                        'Yeni şifrenizi tekrar girin');
                  }
                  if (value != _newPasswordController.text) {
                    return LocaleService.translate('Şifreler eşleşmiyor');
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('İptal')),
          ),
          ElevatedButton(
            onPressed: _isChangingPassword ? null : _changePassword,
            child: _isChangingPassword
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(context.t('Değiştir')),
          ),
        ],
      ),
    );
  }

  Future<void> _changePassword() async {
    if (!_changePasswordFormKey.currentState!.validate()) {
      return;
    }

    setState(() => _isChangingPassword = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      if (!authService.isAuthenticated || authService.user == null) {
        throw Exception('Kullanıcı girişi gerekli');
      }

      final userId = authService.user!['id'];
      if (userId == null) {
        throw Exception('Kullanıcı bilgisi eksik');
      }

      final response = await apiService.changePassword(
        userId: userId.toString(),
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        headers: authService.getAuthHeaders(),
      );

      if (response['success'] == true && mounted) {
        Navigator.of(context).pop(); // Dialog'u kapat
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Şifreniz başarıyla değiştirildi')),
            backgroundColor: Colors.green,
          ),
        );
      } else if (mounted) {
        final errorMessage = response['error'] ??
            LocaleService.translate('Şifre değiştirilemedi');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Password change error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Şifre değiştirirken hata: {error}', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isChangingPassword = false);
      }
    }
  }

  void _showDeleteAccountDialog() {
    _deleteAccountPasswordController.clear();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(dialogContext.t('Hesabımı Sil')),
        content: SingleChildScrollView(
          child: Form(
            key: _deleteAccountFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dialogContext.t('Hesabınızı sildiğinizde puanlarınız, işlem geçmişiniz ve tüm kişisel verileriniz kalıcı olarak silinir. Bu işlem geri alınamaz.'),
                  style: const TextStyle(color: Colors.black87),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _deleteAccountPasswordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: dialogContext.t('Şifreniz'),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return LocaleService.translate(
                          'Onaylamak için şifrenizi girin');
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.t('İptal')),
          ),
          ElevatedButton(
            onPressed: _isDeletingAccount ? null : _deleteAccount,
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: _isDeletingAccount
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(dialogContext.t('Hesabımı Kalıcı Olarak Sil')),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount() async {
    if (!_deleteAccountFormKey.currentState!.validate()) {
      return;
    }

    setState(() => _isDeletingAccount = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      if (!authService.isAuthenticated) {
        throw Exception('Kullanıcı girişi gerekli');
      }

      final response = await apiService.deleteAccount(
        password: _deleteAccountPasswordController.text,
        headers: authService.getAuthHeaders(),
      );

      if (response['success'] == true) {
        await authService.logout();
        if (mounted) {
          Navigator.of(context).pop(); // Dialog'u kapat
          Navigator.of(context).pushNamedAndRemoveUntil(
            '/login',
            (route) => false,
          );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LocaleService.translate(
                  'Hesabınız başarıyla silindi')),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else if (mounted) {
        final errorMessage = response['error'] ??
            LocaleService.translate('Hesap silinemedi');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Delete account error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Hesap silinirken hata: {error}', {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDeletingAccount = false);
      }
    }
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(context.t('Çıkış Yap')),
        content: Text(context.t(
            'Hesabınızdan çıkış yapmak istediğinizden emin misiniz?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.t('İptal')),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final authService = Provider.of<AuthService>(context, listen: false);
              await authService.logout();
              if (mounted) {
                Navigator.of(context).pushReplacementNamed('/login');
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(context.t('Çıkış Yap')),
          ),
        ],
      ),
    );
  }
}
