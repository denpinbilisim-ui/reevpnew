import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/qr_fab.dart';
import '../utils/app_constants.dart';
import '../widgets/custom_button.dart';

class CampaignsScreen extends StatefulWidget {
  const CampaignsScreen({super.key});

  @override
  State<CampaignsScreen> createState() => _CampaignsScreenState();
}

class _CampaignsScreenState extends State<CampaignsScreen> {
  List<dynamic> _campaigns = [];
  bool _isLoading = true;
  String? _selectedCampaignQR;
  bool _isGeneratingQR = false;

  @override
  void initState() {
    super.initState();
    _loadCampaigns();
  }

  Future<void> _loadCampaigns() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      final response = await apiService.get(
        AppConstants.campaignsEndpoint,
        headers: authService.getAuthHeaders(),
      );
      
      if (mounted) {
        setState(() {
          _campaigns = response['campaigns'] ?? [];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(LocaleService.translate(
                  'Kampanyalar yüklenirken hata: {error}', {'error': '$e'}))),
        );
      }
    }
  }

  Future<void> _generateCampaignQR(int campaignId, List<dynamic> products) async {
    setState(() => _isGeneratingQR = true);
    
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      final response = await apiService.post(
        '/api/generate-qr',
        data: {
          'user_id': authService.user?['id'],
          'campaign_id': campaignId,
          'selected_product_id': products.isNotEmpty ? products.first['id'] : null,
        },
        headers: authService.getAuthHeaders(),
      );
      
      final qrCode = (response['qr_data'] ?? response['qr_code'])?.toString();
      if (response['success'] == true && qrCode != null && mounted) {
        setState(() {
          _selectedCampaignQR = qrCode;
        });
        
        // Save QR code to customerQR table
        await _saveQrToDatabase(qrCode, 'campaign', campaignId: campaignId.toString());
        
        _showQRDialog();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll(RegExp(r'(Exception|Network error): '), ''))),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingQR = false);
      }
    }
  }

  Future<void> _saveQrToDatabase(String qrCode, String qrType, {String? campaignId, String? productId}) async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      
      if (!authService.isAuthenticated || authService.user == null) {
        return;
      }
      
      final userId = authService.user!['id'];
      if (userId == null) {
        return;
      }
      
      await apiService.saveCustomerQr(
        userId: userId.toString(),
        qrCode: qrCode,
        qrType: qrType,
        campaignId: campaignId,
        productId: productId,
        headers: authService.getAuthHeaders(),
      );
      
      print('QR kod customerQR tablosuna kaydedildi: $qrCode');
    } catch (e) {
      print('QR kod kaydetme hatası: $e');
      // Hata durumunda kullanıcıya bilgi vermek istemiyoruz, sadece log'luyoruz
    }
  }

  void _showQRDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.cardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _selectedCampaignQR != null && _selectedCampaignQR!.startsWith('CUSTOMER')
                    ? context.t('QR Kodunuz')
                    : context.t('Kampanya QR Kodunuz'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 20),
              
              if (_selectedCampaignQR != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.cardBorder),
                  ),
                  child: QrImageView(
                    data: _selectedCampaignQR!,
                    version: QrVersions.auto,
                    size: 200.0,
                    backgroundColor: Colors.white,
                  ),
                ),
              
              const SizedBox(height: 20),
              
              Text(
                _selectedCampaignQR != null && _selectedCampaignQR!.startsWith('CUSTOMER')
                    ? context.t('Bu QR kodu şubede okutarak puan kazanabilirsiniz.')
                    : context.t('Bu QR kodu şubede okutarak kampanyadan yararlanabilirsiniz.'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.black87,
                ),
              ),
              
              const SizedBox(height: 20),
              
              CustomButton(
                text: context.t('Kapat'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showUpcomingWarning(Map<String, dynamic> campaign) {
    final startDate = _formatDate(campaign['start_date']);
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.cardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule, size: 56, color: Colors.blue),
              const SizedBox(height: 16),
              Text(
                context.t('Kampanya Yakında Başlıyor'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                context.t('Bu kampanya {date} tarihinde geçerli olacaktır. Başlangıç tarihinden sonra QR kod oluşturabilirsiniz.',
                    {'date': startDate}),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.black87,
                    ),
              ),
              const SizedBox(height: 24),
              CustomButton(
                text: context.t('Tamam'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showProductSelectionDialog(Map<String, dynamic> campaign) {
    final campaignProducts = campaign['products'] as List<dynamic>? ?? [];
    if (campaignProducts.length <= 1) {
      _generateCampaignQR(campaign['id'], campaignProducts);
      return;
    }
    List<dynamic> selectedProducts = [];
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.cardDecoration,
            constraints: const BoxConstraints(maxHeight: 500),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.t('Ürün Seçin'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: 20),
                
                Expanded(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: campaign['products']?.length ?? 0,
                    itemBuilder: (context, index) {
                      final product = campaign['products'][index];
                      final isSelected = selectedProducts.any((p) => p['id'] == product['id']);
                      
                      return CheckboxListTile(
                        title: Text(
                          product['name'] ?? '',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                          ),
                        ),
                        subtitle: Text(
                          product['discount_type'] == 'free'
                              ? context.t('Ücretsiz')
                              : context.t('{points} puan - {discount}', {
                                  'points': '${(product['points'] as num?)?.toInt() ?? 0}',
                                  'discount': product['discount_text'] ??
                                      context.t('%{percent} indirim',
                                          {'percent': '${(product['discount'] as num?)?.toInt() ?? 0}'}),
                                }),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.black54,
                          ),
                        ),
                        value: isSelected,
                        activeColor: AppTheme.primaryColor,
                        onChanged: (value) {
                          setDialogState(() {
                            if (value == true) {
                              selectedProducts
                                ..clear()
                                ..add(product);
                            } else {
                              selectedProducts.removeWhere((p) => p['id'] == product['id']);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
                
                const SizedBox(height: 20),
                
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.t('İptal')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomButton(
                        text: context.t('QR Oluştur'),
                        onPressed: selectedProducts.isEmpty ? null : () {
                          Navigator.of(context).pop();
                          _generateCampaignQR(campaign['id'], selectedProducts);
                        },
                        isLoading: _isGeneratingQR,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: AppTheme.backgroundDecoration,
        child: SafeArea(
          child: Column(
            children: [
              // Header with glass effect
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.cardBorder, width: 1),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pushReplacementNamed('/dashboard'),
                      icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 22),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('Kampanyalar'),
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            context.t('Size özel fırsatlar ve ödüller'),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pushNamed('/profile'),
                      icon: const Icon(
                        Icons.account_circle_outlined,
                        color: Colors.black87,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
                    : RefreshIndicator(
                        onRefresh: _loadCampaigns,
                        color: AppTheme.primaryColor,
                        child: _campaigns.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                                children: [
                                  _buildEmptyState(),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                                itemCount: _campaigns.length,
                                itemBuilder: (context, index) {
                                  final campaign = _campaigns[index];
                                  return _buildCampaignCard(campaign);
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: const QrFab(),
      bottomNavigationBar: const AppBottomNav(currentIndex: AppBottomNav.campaigns),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.05),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black.withOpacity(0.1), width: 2),
              ),
              child: Icon(
                Icons.campaign_outlined,
                size: 48,
                color: Colors.black.withOpacity(0.3),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.t('Aktif kampanya bulunmuyor'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.black54,
                    fontSize: 18,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              context.t('Yeni fırsatlar için tekrar kontrol edin'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black38,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignCard(Map<String, dynamic> campaign) {
    final products = campaign['products'] as List<dynamic>? ?? [];
    final hasImage = campaign['image_url'] != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Campaign Image with overlay badge
            if (hasImage)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    child: Image.network(
                      campaign['image_url'],
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        width: double.infinity,
                        height: 180,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppTheme.primaryColor.withOpacity(0.15),
                              AppTheme.secondaryColor.withOpacity(0.1),
                            ],
                          ),
                        ),
                        child: const Icon(
                          Icons.campaign,
                          size: 56,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.local_offer, size: 12, color: Colors.white),
                          const SizedBox(width: 4),
                          Text(
                            context.t('Kampanya'),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.95),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            else
              Container(
                width: double.infinity,
                height: 8,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Campaign Title
                  Text(
                    campaign['title'] ?? '',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Campaign Description
                  if (campaign['description'] != null)
                    Text(
                      campaign['description'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),

                  const SizedBox(height: 14),

                  // Info chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildInfoChip(
                        Icons.calendar_today_outlined,
                        '${_formatDate(campaign['start_date'])} - ${_formatDate(campaign['end_date'])}',
                      ),
                      if (products.isNotEmpty)
                        _buildInfoChip(
                          Icons.inventory_2_outlined,
                          products.length == 1 && products.first['discount_type'] == 'free'
                              ? context.t('Ücretsiz {name}', {'name': '${products.first['name'] ?? ''}'})
                              : context.t('{count} ürün', {'count': '${products.length}'}),
                        ),
                      if (campaign['upcoming'] == true)
                        _buildInfoChip(
                          Icons.schedule_outlined,
                          context.t('Yakında Başlıyor'),
                        ),
                      if (campaign['min_purchase_amount'] != null)
                        _buildInfoChip(
                          Icons.shopping_basket_outlined,
                          context.t('{amount} TL ve \u00fczeri al\u0131\u015fveri\u015fte',
                              {'amount': NumberFormat('0.##').format(campaign['min_purchase_amount'])}),
                        ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Action Button
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          text: context.t('QR Kod Oluştur'),
                          onPressed: () {
                            if (campaign['upcoming'] == true) {
                              _showUpcomingWarning(campaign);
                            } else {
                              _showProductSelectionDialog(campaign);
                            }
                          },
                          icon: Icons.qr_code_2,
                          height: 44,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppTheme.primaryColor.withOpacity(0.7)),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: AppTheme.primaryColor.withOpacity(0.8),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final dt = DateTime.parse(dateStr);
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
    } catch (_) {
      return dateStr.length > 10 ? dateStr.substring(0, 10) : dateStr;
    }
  }
}
