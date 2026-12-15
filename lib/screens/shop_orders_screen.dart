import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';

class ShopOrdersScreen extends StatefulWidget {
  const ShopOrdersScreen({super.key});

  @override
  State<ShopOrdersScreen> createState() => _ShopOrdersScreenState();
}

class _ShopOrdersScreenState extends State<ShopOrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      final response =
          await apiService.getShopOrders(headers: authService.getAuthHeaders());
      if (mounted) {
        setState(() {
          _orders = List<Map<String, dynamic>>.from(response['orders'] ?? []);
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (e) {
      print('Shop orders error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'delivered':
        return AppTheme.successColor;
      case 'cancelled':
        return AppTheme.dangerColor;
      case 'shipped':
        return AppTheme.primaryColor;
      default:
        return AppTheme.warningColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 20, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      context.t('Siparişlerim'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primaryColor))
                  : RefreshIndicator(
                      onRefresh: _loadOrders,
                      child: _orders.isEmpty
                          ? ListView(
                              padding: const EdgeInsets.only(top: 120),
                              children: [
                                Icon(Icons.receipt_long_outlined,
                                    size: 64,
                                    color: Colors.black.withOpacity(0.3)),
                                const SizedBox(height: 16),
                                Text(
                                  context.t(_hasError
                                      ? 'Siparişler yüklenemedi'
                                      : 'Henüz siparişiniz yok'),
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(color: AppTheme.mutedColor),
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: _orders.length,
                              itemBuilder: (context, index) =>
                                  _buildOrderCard(_orders[index]),
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    final textTheme = Theme.of(context).textTheme;
    final status = order['status']?.toString() ?? '';
    final color = _statusColor(status);
    final items = List<Map<String, dynamic>>.from(order['items'] ?? []);
    final trackingNumber = order['tracking_number']?.toString() ?? '';
    final trackingCompany = order['tracking_company']?.toString() ?? '';
    String dateText = '';
    try {
      dateText = DateFormat('dd.MM.yyyy HH:mm')
          .format(DateTime.parse(order['created_at'].toString()));
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('Sipariş #{id}', {'id': '${order['id']}'}),
                  style: textTheme.titleMedium,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.t(order['status_label']?.toString() ?? status),
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (dateText.isNotEmpty) Text(dateText, style: textTheme.bodySmall),
          const SizedBox(height: 12),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '${item['quantity']} x ${item['name']}',
                style: textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_on_outlined,
                  size: 16, color: AppTheme.mutedColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${order['address']}, ${order['district']} / ${order['city']}',
                  style: textTheme.bodySmall,
                ),
              ),
            ],
          ),
          if (trackingNumber.isNotEmpty) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: trackingNumber));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(LocaleService.translate(
                        'Kargo takip numarası kopyalandı'))));
              },
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_outlined,
                      size: 16, color: AppTheme.primaryColor),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      trackingCompany.isEmpty
                          ? trackingNumber
                          : '$trackingCompany: $trackingNumber',
                      style: textTheme.bodySmall
                          ?.copyWith(color: AppTheme.primaryColor),
                    ),
                  ),
                  const Icon(Icons.copy, size: 14, color: AppTheme.mutedColor),
                ],
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.t('Toplam'), style: textTheme.bodyMedium),
              Text(
                formatPrice(order['total_amount'] as num),
                style: textTheme.titleMedium
                    ?.copyWith(color: AppTheme.primaryColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
