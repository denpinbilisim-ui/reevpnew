import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/cart_button.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final cart = Provider.of<CartService>(context, listen: false);
      final response = await apiService.getShopProducts();
      final products =
          List<Map<String, dynamic>>.from(response['products'] ?? []);
      cart.syncWithProducts(products);
      if (mounted) {
        setState(() {
          _products = products;
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (e) {
      print('Shop products error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = true;
        });
      }
    }
  }

  void _changeQuantity(Map<String, dynamic> product, int quantity) {
    final cart = Provider.of<CartService>(context, listen: false);
    if (!cart.setQuantity(product, quantity)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(
                LocaleService.translate('Bu üründen daha fazla eklenemiyor'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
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
                      context.t('Mağaza'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed('/shop-orders'),
                    tooltip: context.t('Siparişlerim'),
                    icon: const Icon(Icons.receipt_long_outlined,
                        color: AppTheme.primaryColor),
                  ),
                  const SizedBox(width: 4),
                  CartButton(
                    tooltip: context.t('Sepetim'),
                    onTap: () => Navigator.of(context).pushNamed('/cart'),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pushNamed('/cart'),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.t('Sepete Git ({count})',
                          {'count': '${cart.count}'})),
                      Text(formatPrice(cart.total)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor));
    }
    if (_hasError || _products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadProducts,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.storefront_outlined,
                      size: 64, color: Colors.black.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text(
                    context.t(_hasError
                        ? 'Ürünler yüklenemedi'
                        : 'Şu anda satışta ürün yok'),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppTheme.mutedColor),
                  ),
                  if (_hasError) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        setState(() => _isLoading = true);
                        _loadProducts();
                      },
                      child: Text(context.t('Tekrar Dene')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 268,
        ),
        itemCount: _products.length,
        itemBuilder: (context, index) => _buildProductCard(_products[index]),
      ),
    );
  }

  Widget _buildProductImage(Map<String, dynamic> product) {
    final imageUrl = product['image_url']?.toString() ?? '';
    const placeholder = ColoredBox(
      color: AppTheme.accentSoft,
      child: Center(
        child: Icon(Icons.local_mall_outlined,
            color: AppTheme.primaryColor, size: 40),
      ),
    );
    if (imageUrl.isEmpty) return placeholder;
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  Widget _buildCartControl(Map<String, dynamic> product) =>
      _CartControl(product: product, onChanged: _changeQuantity);

  Widget _buildProductCard(Map<String, dynamic> product) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppTheme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: const BorderSide(color: AppTheme.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _showProductSheet(product),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 130, child: _buildProductImage(product)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['name']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    Text(
                      formatPrice(product['price'] as num),
                      style: textTheme.titleMedium
                          ?.copyWith(color: AppTheme.primaryColor),
                    ),
                    const SizedBox(height: 8),
                    _buildCartControl(product),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showProductSheet(Map<String, dynamic> product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final textTheme = Theme.of(sheetContext).textTheme;
        final description = product['description']?.toString() ?? '';
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: AspectRatio(
                    aspectRatio: 1.4,
                    child: _buildProductImage(product),
                  ),
                ),
                const SizedBox(height: 16),
                Text(product['name']?.toString() ?? '',
                    style: textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  formatPrice(product['price'] as num),
                  style: textTheme.titleMedium
                      ?.copyWith(color: AppTheme.primaryColor),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppTheme.mutedColor),
                  ),
                ],
                const SizedBox(height: 20),
                _buildCartControl(product),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Ürünün sepet durumuna göre "Sepete Ekle", adet kontrolü veya "Tükendi" gösterir.
class _CartControl extends StatelessWidget {
  final Map<String, dynamic> product;
  final void Function(Map<String, dynamic> product, int quantity) onChanged;

  const _CartControl({required this.product, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final quantity =
        context.watch<CartService>().quantityOf(product['id'] as int);
    if (product['in_stock'] != true) {
      return SizedBox(
        height: 36,
        child: Center(
          child: Text(
            context.t('Tükendi'),
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: AppTheme.dangerColor),
          ),
        ),
      );
    }
    if (quantity == 0) {
      return SizedBox(
        height: 36,
        width: double.infinity,
        child: OutlinedButton(
          onPressed: () => onChanged(product, 1),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: EdgeInsets.zero,
          ),
          child: Text(context.t('Sepete Ekle')),
        ),
      );
    }
    return Center(
      child: QuantityStepper(
        quantity: quantity,
        onDecrement: () => onChanged(product, quantity - 1),
        onIncrement: quantity < CartItem(product, quantity).maxQuantity
            ? () => onChanged(product, quantity + 1)
            : null,
      ),
    );
  }
}
