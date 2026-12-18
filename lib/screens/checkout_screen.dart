import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/address_service.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/custom_text_field.dart';
import 'shop_payment_screen.dart';

/// Teslimat bilgilerini alır, siparişi oluşturur ve PayTR ödemesini başlatır.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const String _deliveryKey = 'shop_delivery';
  static const List<String> _fields = [
    'name', 'email', 'phone', 'tc_kimlik_no', 'address', 'note'
  ];
  static const List<String> _invoiceFields = [
    'invoice_company_name', 'invoice_tax_office', 'invoice_tax_number', 'invoice_tax_id'
  ];

  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    for (final f in [..._fields, ..._invoiceFields]) f: TextEditingController(),
  };

  late final AddressService _addressService =
      AddressService(Provider.of<ApiService>(context, listen: false));

  List<GeoItem> _provinces = [];
  List<GeoItem> _districts = [];
  List<GeoItem> _neighborhoods = [];
  GeoItem? _selectedProvince;
  GeoItem? _selectedDistrict;
  GeoItem? _selectedNeighborhood;
  bool _loadingProvinces = true;
  bool _loadingDistricts = false;
  bool _loadingNeighborhoods = false;

  bool _isSubmitting = false;
  bool _acceptedContracts = false;
  bool _wantsInvoice = false;
  String _distanceSalesContract = '';
  String _cancellationRefundPolicy = '';
  bool _isLoadingContracts = true;

  /// Kaydedilmiş teslimat bilgisindeki il/ilçe/mahalle adları (listeler yüklenince seçilir).
  Map<String, String> _savedRegion = {};

  late final TapGestureRecognizer _distanceSalesTap = TapGestureRecognizer()
    ..onTap = () => _showContract(
        context.t('Mesafeli Satış Sözleşmesi'), _distanceSalesContract);
  late final TapGestureRecognizer _refundPolicyTap = TapGestureRecognizer()
    ..onTap = () => _showContract(
        context.t('İptal ve İade Koşulları'), _cancellationRefundPolicy);

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthService>(context, listen: false).user;
    _controllers['name']!.text = user?['name']?.toString() ?? '';
    _controllers['email']!.text = user?['email']?.toString() ?? '';
    _controllers['phone']!.text = user?['phone']?.toString() ?? '';
    _init();
  }

  Future<void> _init() async {
    await _loadSavedDelivery();
    await _loadProvinces();
    await _restoreSavedRegion();
    _loadContracts();
  }

  Future<void> _loadProvinces() async {
    try {
      final items = await _addressService.provinces();
      if (mounted) {
        setState(() {
          _provinces = items;
          _loadingProvinces = false;
        });
      }
    } catch (e) {
      print('Error loading provinces: $e');
      if (mounted) setState(() => _loadingProvinces = false);
    }
  }

  /// Önceki siparişte seçilen il/ilçe/mahalleyi adlarına göre geri yükler.
  Future<void> _restoreSavedRegion() async {
    final cityName = _savedRegion['city'];
    if (cityName == null || _provinces.isEmpty) return;
    GeoItem? province;
    for (final p in _provinces) {
      if (p.name == cityName) province = p;
    }
    if (province == null) return;
    await _onProvinceChanged(province, restoring: true);
    final districtName = _savedRegion['district'];
    if (districtName == null) return;
    GeoItem? district;
    for (final d in _districts) {
      if (d.name == districtName) district = d;
    }
    if (district == null) return;
    await _onDistrictChanged(district, restoring: true);
    final neighborhoodName = _savedRegion['neighborhood'];
    if (neighborhoodName == null) return;
    for (final n in _neighborhoods) {
      if (n.name == neighborhoodName) {
        setState(() => _selectedNeighborhood = n);
        break;
      }
    }
  }

  Future<void> _onProvinceChanged(GeoItem? province,
      {bool restoring = false}) async {
    setState(() {
      _selectedProvince = province;
      if (!restoring) {
        _selectedDistrict = null;
        _selectedNeighborhood = null;
      }
      _districts = [];
      _neighborhoods = [];
      _loadingDistricts = province != null;
    });
    if (province == null) return;
    try {
      final items = await _addressService.districts(province.id);
      if (mounted && _selectedProvince == province) {
        setState(() {
          _districts = items;
          _loadingDistricts = false;
        });
      }
    } catch (e) {
      print('Error loading districts: $e');
      if (mounted) setState(() => _loadingDistricts = false);
    }
  }

  Future<void> _onDistrictChanged(GeoItem? district,
      {bool restoring = false}) async {
    setState(() {
      _selectedDistrict = district;
      if (!restoring) _selectedNeighborhood = null;
      _neighborhoods = [];
      _loadingNeighborhoods = district != null;
    });
    if (district == null) return;
    try {
      final items = await _addressService.neighborhoods(district.id);
      if (mounted && _selectedDistrict == district) {
        setState(() {
          _neighborhoods = items;
          _loadingNeighborhoods = false;
        });
      }
    } catch (e) {
      print('Error loading neighborhoods: $e');
      if (mounted) setState(() => _loadingNeighborhoods = false);
    }
  }

  Future<void> _loadContracts() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final response = await apiService.getShopContracts();
      if (mounted) {
        setState(() {
          _distanceSalesContract = response['distance_sales_contract']?.toString() ?? '';
          _cancellationRefundPolicy = response['cancellation_refund_policy']?.toString() ?? '';
          _isLoadingContracts = false;
        });
      }
    } catch (e) {
      print('Error loading contracts: $e');
      if (mounted) {
        setState(() {
          _isLoadingContracts = false;
        });
      }
    }
  }

  void _showContract(String title, String body) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Text(body, style: Theme.of(context).textTheme.bodySmall),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.t('Kapat')),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _distanceSalesTap.dispose();
    _refundPolicyTap.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Önceki siparişte girilen teslimat bilgilerini forma doldurur.
  Future<void> _loadSavedDelivery() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_deliveryKey);
      if (raw == null || !mounted) return;
      final saved = Map<String, dynamic>.from(json.decode(raw));
      for (final f in _fields) {
        final value = saved[f]?.toString() ?? '';
        if (f != 'note' && value.isNotEmpty) _controllers[f]!.text = value;
      }
      _savedRegion = {
        for (final k in ['city', 'district', 'neighborhood'])
          if ((saved[k]?.toString() ?? '').isNotEmpty) k: saved[k].toString(),
      };
    } catch (e) {
      print('Error loading delivery info: $e');
    }
  }

  Map<String, dynamic> _deliveryValues() => {
        for (final f in _fields) f: _controllers[f]!.text.trim(),
        'city': _selectedProvince?.name ?? '',
        'district': _selectedDistrict?.name ?? '',
        'neighborhood': _selectedNeighborhood?.name ?? '',
        'wants_invoice': _wantsInvoice,
        if (_wantsInvoice) ...{
          'invoice_company_name': _controllers['invoice_company_name']!.text.trim(),
          'invoice_tax_office': _controllers['invoice_tax_office']!.text.trim(),
          'invoice_tax_number': _controllers['invoice_tax_number']!.text.trim(),
          'invoice_tax_id': _controllers['invoice_tax_id']!.text.trim(),
        },
      };

  /// PayTR bildirimi sunucuya ulaşana kadar sipariş durumunu yoklar.
  /// Ödeme onaylandıysa true, başarısızsa false, henüz belli değilse null döner.
  Future<bool?> _checkPayment(int orderId, {required int attempts}) async {
    final apiService = Provider.of<ApiService>(context, listen: false);
    final headers =
        Provider.of<AuthService>(context, listen: false).getAuthHeaders();
    for (var i = 0; i < attempts; i++) {
      if (i > 0) await Future.delayed(const Duration(milliseconds: 1500));
      try {
        final response =
            await apiService.getShopOrder(orderId: orderId, headers: headers);
        final status = response['order']?['status']?.toString();
        if (status == 'failed') return false;
        if (status != null && status != 'pending_payment') return true;
      } catch (e) {
        print('Order status error: $e');
      }
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    // Sözleşme onayı kontrolü
    if (!_acceptedContracts) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('Lütfen tüm sözleşmeleri okuyup onaylayın'))),
      );
      return;
    }

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final cart = Provider.of<CartService>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _isSubmitting = true);
    try {
      final delivery = _deliveryValues();
      final response = await apiService.createShopOrder(
        items: [
          for (final i in cart.items)
            {'product_id': i.productId, 'quantity': i.quantity},
        ],
        delivery: delivery,
        headers: authService.getAuthHeaders(),
        acceptedDistanceSales: _acceptedContracts,
        acceptedPreInfo: _acceptedContracts,
      );
      final orderId = response['order']['id'] as int;
      final paymentUrl = response['payment_url'].toString();

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_deliveryKey, json.encode(delivery));

      // true: PayTR başarılı sayfasına yönlendi, false: başarısız, null: kullanıcı kapattı
      final redirected = await navigator.push<bool>(MaterialPageRoute(
        builder: (_) => ShopPaymentScreen(paymentUrl: paymentUrl),
      ));
      if (!mounted) return;

      final confirmed =
          await _checkPayment(orderId, attempts: redirected == true ? 8 : 1);
      if (!mounted) return;

      if (confirmed == true || (redirected == true && confirmed == null)) {
        cart.clear();
        await showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.check_circle_outline,
                color: AppTheme.successColor, size: 48),
            title: Text(dialogContext.t('Siparişiniz Alındı')),
            content: Text(dialogContext.t(confirmed == true
                ? 'Ödemeniz onaylandı. Siparişinizin durumunu Siparişlerim bölümünden takip edebilirsiniz.'
                : 'Ödemeniz işleniyor. Onaylandığında siparişiniz Siparişlerim bölümünde görünecek.')),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(dialogContext.t('Tamam')),
              ),
            ],
          ),
        );
        navigator.pushNamedAndRemoveUntil(
          '/shop-orders',
          (route) => route.isFirst || route.settings.name == '/dashboard',
        );
      } else {
        messenger.showSnackBar(SnackBar(
          content: Text(LocaleService.translate(
              'Ödeme tamamlanmadı. Kartınızdan çekim yapılmadı, tekrar deneyebilirsiniz.')),
        ));
      }
    } catch (e) {
      final message = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Network error: ', '');
      messenger.showSnackBar(SnackBar(
        content: Text(
            LocaleService.translate('Sipariş oluşturulamadı: {error}', {'error': message})),
      ));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? LocaleService.translate('Bu alan zorunludur')
      : null;

  String? _emailValidator(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return LocaleService.translate('Bu alan zorunludur');
    if (!v.contains('@') || !v.contains('.')) {
      return LocaleService.translate('Geçerli bir e-posta adresi girin');
    }
    return null;
  }

  /// Opsiyonel; girildiyse 11 haneli rakam olmalı.
  String? _tcValidator(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (v.length != 11 || !RegExp(r'^\d+$').hasMatch(v)) {
      return LocaleService.translate('Geçerli bir TC Kimlik No girin');
    }
    return null;
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 16),
      child: Text(
        required ? '$label *' : label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppTheme.textColor,
            ),
      ),
    );
  }

  Widget _geoDropdown({
    required String hint,
    required GeoItem? value,
    required List<GeoItem> items,
    required bool loading,
    required ValueChanged<GeoItem?>? onChanged,
  }) {
    return DropdownButtonFormField<GeoItem>(
      initialValue: value,
      isExpanded: true,
      hint: Text(
        loading ? context.t('Yükleniyor...') : hint,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.mutedColor,
            ),
        overflow: TextOverflow.ellipsis,
      ),
      items: [
        for (final item in items)
          DropdownMenuItem(
            value: item,
            child: Text(item.name,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
      ],
      onChanged: onChanged,
      validator: (v) =>
          v == null ? LocaleService.translate('Bu alan zorunludur') : null,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Colors.black87,
          ),
      decoration: InputDecoration(
        filled: true,
        fillColor: AppTheme.accentSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        // Boş alana dokununca klavye kapansın (özellikle iOS'ta çok satırlı
        // adres alanında Enter tuşu klavyeyi kapatmıyor)
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(context.t('Teslimat Bilgileri'),
                        style: textTheme.headlineMedium),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  // Liste kaydırılırken klavye otomatik kapansın
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    _fieldLabel(context.t('Ad Soyad'), required: true),
                    CustomTextField(
                      controller: _controllers['name']!,
                      label: context.t('Ad Soyad'),
                      hintText: context.t('Ad Soyad'),
                      validator: _required,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel(context.t('E-posta'),
                                  required: true),
                              CustomTextField(
                                controller: _controllers['email']!,
                                label: context.t('E-posta'),
                                hintText: context.t('E-posta'),
                                keyboardType: TextInputType.emailAddress,
                                validator: _emailValidator,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _fieldLabel(context.t('Telefon'),
                                  required: true),
                              CustomTextField(
                                controller: _controllers['phone']!,
                                label: context.t('Telefon'),
                                hintText: context.t('Telefon'),
                                keyboardType: TextInputType.phone,
                                validator: (value) {
                                  final digits =
                                      (value ?? '').replaceAll(RegExp(r'\D'), '');
                                  return digits.length < 10
                                      ? LocaleService.translate(
                                          'Geçerli bir telefon numarası girin')
                                      : null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    _fieldLabel(context.t('TC Kimlik No')),
                    CustomTextField(
                      controller: _controllers['tc_kimlik_no']!,
                      label: context.t('TC Kimlik No'),
                      hintText: context.t('11 haneli TC Kimlik No'),
                      keyboardType: TextInputType.number,
                      maxLength: 11,
                      validator: _tcValidator,
                    ),
                    _fieldLabel(context.t('Teslimat Bölgesi'), required: true),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _geoDropdown(
                            hint: context.t('İl seçin...'),
                            value: _selectedProvince,
                            items: _provinces,
                            loading: _loadingProvinces,
                            onChanged: _isSubmitting
                                ? null
                                : (v) => _onProvinceChanged(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _geoDropdown(
                            hint: context.t('İlçe seçin...'),
                            value: _selectedDistrict,
                            items: _districts,
                            loading: _loadingDistricts,
                            onChanged: _selectedProvince == null || _isSubmitting
                                ? null
                                : (v) => _onDistrictChanged(v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _geoDropdown(
                            hint: context.t('Mahalle seçin...'),
                            value: _selectedNeighborhood,
                            items: _neighborhoods,
                            loading: _loadingNeighborhoods,
                            onChanged:
                                _selectedDistrict == null || _isSubmitting
                                    ? null
                                    : (v) => setState(
                                        () => _selectedNeighborhood = v),
                          ),
                        ),
                      ],
                    ),
                    _fieldLabel(context.t('Cadde / Sokak / Bina-Daire No'),
                        required: true),
                    CustomTextField(
                      controller: _controllers['address']!,
                      label: context.t('Cadde / Sokak / Bina-Daire No'),
                      hintText: context.t('Örn: Atatürk Cad. No:12 D:5'),
                      maxLines: 3,
                      validator: (value) => (value ?? '').trim().length < 10
                          ? LocaleService.translate(
                              'Lütfen açık adresinizi girin')
                          : null,
                    ),
                    _fieldLabel(context.t('Sipariş Notu (isteğe bağlı)')),
                    CustomTextField(
                      controller: _controllers['note']!,
                      label: context.t('Sipariş Notu (isteğe bağlı)'),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 16),

                    // Fatura İsteği
                    CheckboxListTile(
                      value: _wantsInvoice,
                      onChanged: (value) {
                        setState(() {
                          _wantsInvoice = value ?? false;
                        });
                      },
                      title: Text(
                        context.t('Fatura bilgilerimi eklemek istiyorum'),
                        style: textTheme.bodyMedium,
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (_wantsInvoice) ...[
                      const SizedBox(height: 8),
                      CustomTextField(
                        controller: _controllers['invoice_company_name']!,
                        label: context.t('Firma Ünvanı'),
                        prefixIcon: Icons.business_outlined,
                        validator: (value) {
                          if (_wantsInvoice &&
                              (value == null || value.trim().isEmpty)) {
                            return LocaleService.translate('Bu alan zorunludur');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _controllers['invoice_tax_office']!,
                        label: context.t('Vergi Dairesi'),
                        prefixIcon: Icons.account_balance_outlined,
                        validator: (value) {
                          if (_wantsInvoice &&
                              (value == null || value.trim().isEmpty)) {
                            return LocaleService.translate('Bu alan zorunludur');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _controllers['invoice_tax_number']!,
                        label: context.t('Vergi Numarası'),
                        prefixIcon: Icons.numbers_outlined,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (_wantsInvoice &&
                              (value == null || value.trim().isEmpty)) {
                            return LocaleService.translate('Bu alan zorunludur');
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _controllers['invoice_tax_id']!,
                        label: context.t('Vergi Kimlik Numarası'),
                        prefixIcon: Icons.fingerprint_outlined,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (_wantsInvoice &&
                              (value == null || value.trim().isEmpty)) {
                            return LocaleService.translate('Bu alan zorunludur');
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: 8),

                    // Tek sözleşme onayı; metindeki linkler sözleşmeleri açar
                    if (_isLoadingContracts)
                      const Center(child: CircularProgressIndicator())
                    else
                      CheckboxListTile(
                        value: _acceptedContracts,
                        onChanged: (value) {
                          setState(() {
                            _acceptedContracts = value ?? false;
                          });
                      },
                        title: Text.rich(
                          TextSpan(
                            style: textTheme.bodyMedium,
                            children: [
                              TextSpan(
                                text: context.t('Mesafeli Satış Sözleşmesi'),
                                style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w600,
                                ),
                                recognizer: _distanceSalesTap,
                              ),
                              TextSpan(text: ' ${context.t('ve')} '),
                              TextSpan(
                                text: context.t('İptal ve İade Koşulları'),
                                style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  decoration: TextDecoration.underline,
                                  fontWeight: FontWeight.w600,
                                ),
                                recognizer: _refundPolicyTap,
                              ),
                              TextSpan(
                                text:
                                    context.t("'nı okudum, kabul ediyorum."),
                              ),
                            ],
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                      ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: AppTheme.cardDecoration,
                      child: Column(
                        children: [
                          for (final item in cart.items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${item.quantity} x ${item.product['name']}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.bodyMedium,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(formatPrice(item.lineTotal),
                                      style: textTheme.bodyMedium),
                                ],
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(context.t('Kargo'),
                                  style: textTheme.bodyMedium
                                      ?.copyWith(color: AppTheme.mutedColor)),
                              Text(context.t('Ücretsiz'),
                                  style: textTheme.bodyMedium
                                      ?.copyWith(color: AppTheme.mutedColor)),
                            ],
                          ),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(context.t('Toplam'),
                                  style: textTheme.titleMedium),
                              Text(formatPrice(cart.total),
                                  style: textTheme.titleMedium?.copyWith(
                                      color: AppTheme.primaryColor)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: ElevatedButton.icon(
            onPressed: _isSubmitting || cart.isEmpty || !_acceptedContracts
                ? null
                : _submit,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_outline, size: 18),
            label: Text(context.t('Güvenli Ödemeye Geç')),
          ),
        ),
      ),
    );
  }
}
