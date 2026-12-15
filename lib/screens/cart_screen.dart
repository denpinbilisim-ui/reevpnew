import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/cart_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/cart_button.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    final textTheme = Theme.of(context).textTheme;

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
                    child: Text(context.t('Sepetim'),
                        style: textTheme.headlineMedium),
                  ),
                ],
              ),
            ),
            Expanded(
              child: cart.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.shopping_cart_outlined,
                              size: 64, color: Colors.black.withOpacity(0.3)),
                          const SizedBox(height: 16),
                          Text(
                            context.t('Sepetiniz boş'),
                            style: textTheme.titleMedium
                                ?.copyWith(color: AppTheme.mutedColor),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      itemCount: cart.items.length,
                      separatorBuilder: (_, __) => const Divider(height: 24),
                      itemBuilder: (context, index) =>
                          _buildItem(context, cart, cart.items[index]),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppTheme.cardBorder)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildSummaryRow(
                      context,
                      context.t('Kargo'),
                      context.t('Ücretsiz'),
                    ),
                    const SizedBox(height: 4),
                    _buildSummaryRow(
                      context,
                      context.t('Toplam'),
                      formatPrice(cart.total),
                      emphasize: true,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.of(context).pushNamed('/checkout'),
                        child: Text(context.t('Siparişi Tamamla')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryRow(BuildContext context, String label, String value,
      {bool emphasize = false}) {
    final textTheme = Theme.of(context).textTheme;
    final style = emphasize
        ? textTheme.titleMedium
        : textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [Text(label, style: style), Text(value, style: style)],
    );
  }

  Widget _buildItem(BuildContext context, CartService cart, CartItem item) {
    final textTheme = Theme.of(context).textTheme;
    final imageUrl = item.product['image_url']?.toString() ?? '';
    const placeholder = ColoredBox(
      color: AppTheme.accentSoft,
      child: Icon(Icons.local_mall_outlined, color: AppTheme.primaryColor),
    );
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 64,
            height: 64,
            child: imageUrl.isEmpty
                ? placeholder
                : Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => placeholder,
                  ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.product['name']?.toString() ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                formatPrice(item.lineTotal),
                style: textTheme.labelLarge
                    ?.copyWith(color: AppTheme.primaryColor),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        QuantityStepper(
          quantity: item.quantity,
          onDecrement: () => cart.setQuantity(item.product, item.quantity - 1),
          onIncrement: item.quantity < item.maxQuantity
              ? () => cart.setQuantity(item.product, item.quantity + 1)
              : null,
        ),
      ],
    );
  }
}
