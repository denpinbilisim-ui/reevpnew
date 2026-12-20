import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/qr_fab.dart';
import '../widgets/custom_button.dart';

class WheelScreen extends StatefulWidget {
  const WheelScreen({super.key});

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  bool _isSpinning = false;
  bool _canSpin = false;
  bool _requiresGrant = false;
  int _grantCount = 0;
  Map<String, dynamic>? _campaign;
  String? _nextSpinAt;
  Map<String, dynamic>? _lastPrize;
  List<dynamic> _prizes = [];
  List<dynamic> _history = [];
  bool _isLoadingHistory = false;

  AnimationController? _spinController;
  double _currentAngle = 0;

  @override
  void initState() {
    super.initState();
    _loadWheelStatus();
  }

  @override
  void dispose() {
    _spinController?.dispose();
    super.dispose();
  }

  Future<void> _loadWheelStatus() async {
    setState(() => _isLoading = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      final response = await apiService.getWheelStatus(
        userId: authService.user?['id']?.toString() ?? '',
        headers: authService.getAuthHeaders(),
      );

      if (mounted) {
        setState(() {
          _canSpin = response['can_spin'] == true;
          _requiresGrant = response['requires_grant'] == true;
          _grantCount = response['grant_count'] ?? 0;
          _campaign = response['campaign'];
          _nextSpinAt = response['next_spin_at'];
          _lastPrize = response['last_prize'];
          _prizes = response['prizes'] ?? [];
          _isLoading = false;
        });
        _loadWheelHistory();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(LocaleService.translate(
                  'Çark durumu yüklenemedi: {error}', {'error': '$e'}))),
        );
      }
    }
  }

  Future<void> _spin() async {
    if (_isSpinning || !_canSpin) return;

    setState(() => _isSpinning = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      final response = await apiService.spinWheel(
        userId: authService.user?['id']?.toString() ?? '',
        headers: authService.getAuthHeaders(),
      );

      if (response['success'] == true) {
        final prize = response['prize'] as Map<String, dynamic>;
        final prizeIndex = _prizes.indexWhere((p) => p['id'] == prize['id']);
        final segmentAngle = 2 * math.pi / _prizes.length;
        final targetAngle = prizeIndex * segmentAngle;

        _spinController = AnimationController(
          duration: const Duration(seconds: 4),
          vsync: this,
        );

        final startAngle = _currentAngle;
        final fullSpins = 5 * 2 * math.pi;
        final endAngle = startAngle + fullSpins + (2 * math.pi - targetAngle - segmentAngle / 2);

        final animation = CurvedAnimation(
          parent: _spinController!,
          curve: Curves.easeOutCubic,
        );

        _spinController!.addListener(() {
          setState(() {
            _currentAngle = startAngle + (endAngle - startAngle) * animation.value;
          });
        });

        _spinController!.addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            setState(() {
              _isSpinning = false;
              _canSpin = response['can_spin'] == true;
              _grantCount = response['grant_count'] ?? _grantCount;
              _nextSpinAt = response['next_spin_at'];
            });
            _showPrizeDialog(
              prize,
              response['remaining_points'],
              response['redemption'],
              spinId: response['spin_id'],
              needsInfo: response['needs_info'] == true,
              requiredInfo: List<dynamic>.from(response['required_info'] ?? []),
            );
          }
        });

        _spinController!.forward();
      } else {
        if (mounted) {
          setState(() => _isSpinning = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(response['error'] ??
                    LocaleService.translate('Çark çevrilemedi'))),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSpinning = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(LocaleService.translate('Çark çevrilemedi: {error}',
                  {'error': '$e'}))),
        );
      }
    }
  }

  void _showPrizeDialog(
    Map<String, dynamic> prize,
    dynamic remainingPoints,
    dynamic redemption, {
    dynamic spinId,
    bool needsInfo = false,
    List<dynamic> requiredInfo = const [],
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: AppTheme.cardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                prize['prize_type'] == 'points'
                    ? Icons.celebration
                    : Icons.card_giftcard,
                size: 64,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 16),
              Text(
                context.t('Tebrikler!'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                prize['name'] ?? '',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),
              if (prize['prize_type'] == 'points')
                Text(
                  context.t('{points} puan hesabınıza eklendi!',
                      {'points': '${prize['points_amount']}'}),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black87,
                      ),
                )
              else if (prize['prize_type'] == 'gift' && redemption == null)
                Text(
                  context.t('Hediyeniz tarafınıza ulaştırılacaktır.'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black87,
                      ),
                )
              else if (redemption != null)
                Column(
                  children: [
                    Text(
                      context.t('Kazandığınız ürün: {name}',
                          {'name': '${redemption['product_name']}'}),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                          ),
                    ),
                    const SizedBox(height: 16),
                    if (redemption['qr_code_image'] != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          base64Decode(
                            (redemption['qr_code_image'] as String)
                                .split(',')
                                .last,
                          ),
                          width: 180,
                          height: 180,
                        ),
                      )
                    else if (redemption['qr_code_data'] != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: QrImageView(
                          data: redemption['qr_code_data'],
                          version: QrVersions.auto,
                          size: 180,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      context.t('Onay Kodu: {code}',
                          {'code': '${redemption['confirmation_code']}'}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.t('Bu QR kodunu şubede göstererek ürününüzü alabilirsiniz.'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.black54,
                          ),
                    ),
                  ],
                ),
              if (needsInfo && spinId != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.orange.withOpacity(0.4)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.local_shipping_outlined, color: Colors.orange, size: 28),
                      const SizedBox(height: 6),
                      Text(
                        context.t('Hediyeniz kargolanacak. Teslimat için iletişim bilgilerinizi girmelisiniz.'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.black87,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (needsInfo && spinId != null)
                CustomButton(
                  text: context.t('Bilgileri Gir'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _showDeliveryInfoDialog(
                      spinId: spinId is int ? spinId : int.tryParse('$spinId') ?? 0,
                      requiredInfo: requiredInfo,
                    );
                  },
                  icon: Icons.edit_location_alt,
                )
              else
                CustomButton(
                  text: context.t('Tamam'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    _loadWheelStatus();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeliveryInfoDialog({
    required int spinId,
    required List<dynamic> requiredInfo,
    Map<String, dynamic>? existingInfo,
  }) {
    final controllers = <String, TextEditingController>{
      'name': TextEditingController(text: existingInfo?['name']?.toString() ?? ''),
      'phone': TextEditingController(text: existingInfo?['phone']?.toString() ?? ''),
      'address': TextEditingController(text: existingInfo?['address']?.toString() ?? ''),
      'note': TextEditingController(text: existingInfo?['note']?.toString() ?? ''),
    };
    final labels = {
      'name': 'Ad Soyad',
      'phone': 'Telefon',
      'address': 'Adres',
      'note': 'Not (opsiyonel)',
    };
    String labelOf(String key) =>
        LocaleService.translate(labels[key] ?? key);
    bool isSubmitting = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: AppTheme.cardDecoration,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_shipping_outlined, size: 48, color: AppTheme.primaryColor),
                  const SizedBox(height: 12),
                  Text(
                    context.t('Teslimat Bilgileri'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.t('Hediyenizin size ulaşması için bilgilerinizi girin.'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
                  ),
                  const SizedBox(height: 16),
                  ...requiredInfo.map((field) {
                    final key = field.toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: controllers[key],
                        decoration: InputDecoration(
                          labelText: labelOf(key),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        keyboardType: key == 'phone'
                            ? TextInputType.phone
                            : (key == 'address' || key == 'note'
                                ? TextInputType.multiline
                                : TextInputType.text),
                        maxLines: key == 'address' || key == 'note' ? 2 : 1,
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: isSubmitting ? null : () => Navigator.of(context).pop(),
                          child: Text(context.t('Vazgeç')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          text: context.t('Gönder'),
                          isLoading: isSubmitting,
                          onPressed: () async {
                            // Zorunlu alan kontrolü
                            for (final field in requiredInfo) {
                              final key = field.toString();
                              if (key != 'note' &&
                                  (controllers[key]?.text.trim().isEmpty ?? true)) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(LocaleService.translate(
                                          '{field} alanı zorunludur',
                                          {'field': labelOf(key)}))),
                                );
                                return;
                              }
                            }
                            setDialogState(() => isSubmitting = true);
                            try {
                              final authService = Provider.of<AuthService>(context, listen: false);
                              final apiService = Provider.of<ApiService>(context, listen: false);
                              final info = <String, dynamic>{};
                              for (final key in controllers.keys) {
                                if (requiredInfo.contains(key)) {
                                  info[key] = controllers[key]!.text.trim();
                                }
                              }
                              final response = await apiService.submitWheelDeliveryInfo(
                                spinId: spinId,
                                info: info,
                                headers: authService.getAuthHeaders(),
                              );
                              if (!mounted) return;
                              if (response['success'] == true) {
                                Navigator.of(context).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(response['message'] ??
                                          LocaleService.translate('Bilgileriniz alındı'))),
                                );
                                _loadWheelStatus();
                                _loadWheelHistory();
                              } else {
                                setDialogState(() => isSubmitting = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(response['error'] ??
                                          LocaleService.translate('Gönderilemedi'))),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                setDialogState(() => isSubmitting = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text(LocaleService.translate(
                                          'Hata: {error}', {'error': '$e'}))),
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _formatNextSpin(String? isoString) {
    if (isoString == null) return '';
    try {
      final dt = DateTime.parse(isoString);
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return isoString;
    }
  }

  @override
  Widget build(BuildContext context) {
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
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        context.t('Şans Çarkı'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    IconButton(
                      onPressed: _loadWheelStatus,
                      icon: const Icon(Icons.refresh, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              // Content
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.primaryColor))
                    : _prizes.isEmpty
                        ? _buildEmptyState()
                        : _buildWheelContent(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: const QrFab(),
      bottomNavigationBar: const AppBottomNav(currentIndex: AppBottomNav.wheel),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.casino_outlined,
            size: 64,
            color: Colors.black.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            context.t('Şu anda çark için ödül tanımlı değil'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.black54,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildWheelContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      child: Column(
        children: [
          // Campaign banner
          if (_campaign != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
              child: Row(
                children: [
                  const Icon(Icons.campaign, color: Colors.white, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t('{name} Kampanyası',
                              {'name': '${_campaign!['name']}'}),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.t('{threshold} TL ve üzeri alışverişlerde 1 çark hakkı',
                              {'threshold': '${_campaign!['threshold']}'}),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white.withOpacity(0.85),
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.t('Çark hakkınız: {count}', {'count': '$_grantCount'}),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          // Grant required card
          if (!_canSpin && _requiresGrant && _nextSpinAt == null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t('Çark çevirmek için {threshold} TL ve üzeri alışveriş yapmalısınız.',
                          {'threshold': '${_campaign?['threshold'] ?? ''}'}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          // Status card
          if (!_canSpin && _nextSpinAt != null)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppTheme.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.t('Bu hafta çarkı çevirdiniz'),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.black87,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.t('Tekrar çevirme: {date}',
                              {'date': _formatNextSpin(_nextSpinAt)}),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.black54,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          // Last prize info
          if (_lastPrize != null && !_canSpin)
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: AppTheme.cardDecoration,
              child: Row(
                children: [
                  Icon(
                    _lastPrize!['prize_type'] == 'points'
                        ? Icons.celebration
                        : Icons.card_giftcard,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t('Son ödülünüz: {name}',
                          {'name': '${_lastPrize!['name']}'}),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          // Wheel
          _buildWheel(),
          const SizedBox(height: 24),
          // Spin button
          CustomButton(
            text: _canSpin
                ? context.t('Çarkı Çevir')
                : (_nextSpinAt != null
                    ? context.t('Tekrar Pazartesi')
                    : context.t('Alışverişle Hak Kazan')),
            onPressed: _canSpin && !_isSpinning ? _spin : null,
            isLoading: _isSpinning,
            icon: Icons.casino,
          ),
          const SizedBox(height: 24),
          // Prize list
          _buildPrizeList(),
          const SizedBox(height: 24),
          // History
          _buildHistorySection(),
        ],
      ),
    );
  }

  Widget _buildWheel() {
    // Ekran genisligine gore buyut (en fazla 360px)
    final wheelSize =
        math.min(MediaQuery.of(context).size.width - 24, 360.0);
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Wheel
          Transform.rotate(
            angle: _currentAngle,
            child: CustomPaint(
              size: Size(wheelSize, wheelSize),
              painter: WheelPainter(prizes: _prizes),
            ),
          ),
          // Center hub
          Container(
            width: wheelSize * 0.17,
            height: wheelSize * 0.17,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.primaryColor,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.star,
              color: Colors.white,
              size: wheelSize * 0.08,
            ),
          ),
          // Pointer arrow at top
          Positioned(
            top: 0,
            child: CustomPaint(
              size: Size(wheelSize * 0.11, wheelSize * 0.11),
              painter: PointerPainter(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrizeList() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('Ödüller'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.black87,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          ...(_prizes.map((prize) => _buildPrizeItem(prize)).toList()),
        ],
      ),
    );
  }

  Widget _buildPrizeItem(Map<String, dynamic> prize) {
    final color = _parseColor(prize['color']);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              prize['name'] ?? '',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                  ),
            ),
          ),
          Text(
            prize['prize_type'] == 'points'
                ? context.t('{points} puan', {'points': '${prize['points_amount']}'})
                : (prize['prize_type'] == 'gift'
                    ? context.t('Hediye')
                    : context.t('Ürün')),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return AppTheme.primaryColor;
    try {
      final hex = hexString.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AppTheme.primaryColor;
    }
  }

  Future<void> _loadWheelHistory() async {
    setState(() => _isLoadingHistory = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      final response = await apiService.getWheelHistory(
        userId: authService.user?['id']?.toString() ?? '',
        headers: authService.getAuthHeaders(),
      );

      if (mounted) {
        setState(() {
          _history = response['history'] ?? [];
          _isLoadingHistory = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingHistory = false);
      }
    }
  }

  Widget _buildHistorySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              Text(
                context.t('Geçmiş Kazanımlarım'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_isLoadingHistory)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            )
          else if (_history.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  context.t('Henüz çark kazanımınız yok'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.black54,
                      ),
                ),
              ),
            )
          else
            ..._history.map((item) => _buildHistoryItem(item)).toList(),
        ],
      ),
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> item) {
    final prizeType = item['prize_type'] ?? 'points';
    final isProduct = prizeType == 'product' || prizeType == 'gift';
    final isConfirmed = item['is_confirmed'] == true;
    final needsInfo = item['needs_info'] == true;
    final deliveryStatus = item['delivery_status'];
    final spunAt = item['spun_at'] != null ? _formatNextSpin(item['spun_at']) : '';

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: Icon(
        isProduct ? Icons.card_giftcard : Icons.celebration,
        color: AppTheme.primaryColor,
      ),
      title: Text(
        item['prize_name'] ?? '',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.black87,
              fontWeight: FontWeight.bold,
            ),
      ),
      subtitle: Text(
        isProduct
            ? context.t('{type} - {date}', {
                'type': prizeType == 'gift'
                    ? context.t('Hediye')
                    : context.t('Ürün ödülü'),
                'date': spunAt,
              })
            : context.t('{points} puan - {date}', {
                'points': '${item['points_awarded'] ?? 0}',
                'date': spunAt,
              }),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.black54,
            ),
      ),
      trailing: needsInfo
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.orange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                context.t('Bilgi Gerekli'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          : (isProduct
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: deliveryStatus == 'shipped'
                        ? Colors.green
                        : (isConfirmed ? Colors.green : Colors.orange),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    context.t(deliveryStatus == 'shipped'
                        ? 'Gönderildi'
                        : (isConfirmed ? 'Teslim Edildi' : 'Bekliyor')),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null),
      children: [
        if (needsInfo) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.t('Hediyeniz kargolanacak. Teslimat için iletişim bilgilerinizi girin.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
          ),
          CustomButton(
            text: context.t('Bilgileri Gir'),
            icon: Icons.edit_location_alt,
            height: 40,
            onPressed: () {
              _showDeliveryInfoDialog(
                spinId: item['id'] is int ? item['id'] : int.tryParse('${item['id']}') ?? 0,
                requiredInfo: List<dynamic>.from(item['required_info'] ?? []),
                existingInfo: item['delivery_info'] is Map
                    ? Map<String, dynamic>.from(item['delivery_info'] as Map)
                    : null,
              );
            },
          ),
          const SizedBox(height: 8),
        ],
        if (deliveryStatus == 'info_received' || deliveryStatus == 'shipped') ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.t(deliveryStatus == 'shipped'
                  ? 'Bilgileriniz alındı, hediyeniz gönderildi.'
                  : 'Bilgileriniz alındı, hediyeniz hazırlanıyor.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
          ),
        ],
        if (prizeType == 'product' ||
            (prizeType == 'gift' && item['qr_code_data'] != null)) ...[
          if (item['qr_code_image'] != null)
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  base64Decode(
                    (item['qr_code_image'] as String).split(',').last,
                  ),
                  width: 160,
                  height: 160,
                ),
              ),
            )
          else if (item['qr_code_data'] != null)
            Center(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: QrImageView(
                  data: item['qr_code_data'],
                  version: QrVersions.auto,
                  size: 160,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
          const SizedBox(height: 12),
          if (item['product_name'] != null)
            Text(
              context.t(prizeType == 'gift' ? 'Hediye: {name}' : 'Ürün: {name}',
                  {'name': '${item['product_name']}'}),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          const SizedBox(height: 4),
          if (item['confirmation_code'] != null)
            Text(
              context.t('Onay Kodu: {code}',
                  {'code': '${item['confirmation_code']}'}),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.primaryColor,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          const SizedBox(height: 8),
          Text(
            context.t(isConfirmed
                ? 'Bu ödül teslim edildi.'
                : 'Bu QR kodunu şubede göstererek ürününüzü alabilirsiniz.'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.black54,
                ),
          ),
        ] else if (prizeType == 'gift') ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.t(deliveryStatus == 'shipped'
                  ? 'Hediyeniz gönderildi.'
                  : 'Hediyeniz tarafınıza ulaştırılacaktır.'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              context.t('{points} puan hesabınıza eklendi.',
                  {'points': '${item['points_awarded'] ?? 0}'}),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}

class WheelPainter extends CustomPainter {
  final List<dynamic> prizes;

  WheelPainter({required this.prizes});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final segmentAngle = 2 * math.pi / prizes.length;

    for (int i = 0; i < prizes.length; i++) {
      final prize = prizes[i];
      final startAngle = i * segmentAngle - math.pi / 2;
      final sweepAngle = segmentAngle;

      // Segment color
      final hexColor = (prize['color'] as String?)?.replaceAll('#', '') ?? '8B5E3C';
      final color = Color(int.parse('FF$hexColor', radix: 16));

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Segment border
      final borderPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Prize text: dilim boyunca (merkezden kenara dogru) tek satir, okunakli buyuklukte
      final textAngle = startAngle + sweepAngle / 2;
      final textRadius = radius * 0.66;
      final textX = center.dx + textRadius * math.cos(textAngle);
      final textY = center.dy + textRadius * math.sin(textAngle);

      final label = _shortName(prize['name'] ?? '');
      final maxWidth = radius * 0.66;
      double fontSize =
          (maxWidth / ((label.isEmpty ? 1 : label.length) * 0.62))
              .clamp(6.0, 13.0);

      TextStyle style(double size) => TextStyle(
            color: Colors.white,
            fontSize: size,
            fontWeight: FontWeight.bold,
            shadows: const [
              Shadow(color: Colors.black45, blurRadius: 3),
            ],
          );

      TextPainter textPainter = TextPainter(
        text: TextSpan(text: label, style: style(fontSize)),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout();

      // Metin hala dilimden uzunsa gercek genisligine gore kucult
      if (textPainter.width > maxWidth) {
        fontSize *= maxWidth / textPainter.width;
        textPainter = TextPainter(
          text: TextSpan(text: label, style: style(fontSize)),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout();
      }

      // Sol yaridaki dilimlerde yazi ters gorunmesin diye 180° cevir
      double rotation = textAngle;
      if (math.cos(rotation) < 0) rotation += math.pi;

      canvas.save();
      canvas.translate(textX, textY);
      canvas.rotate(rotation);
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  String _shortName(String name) {
    if (name.length <= 22) return name;
    return '${name.substring(0, 20)}..';
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.red
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(size.width / 2, size.height);
    path.lineTo(0, 0);
    path.lineTo(size.width, 0);
    path.close();

    canvas.drawPath(path, paint);

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
