import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

String formatPrice(num value) =>
    '${NumberFormat('#,##0.00', 'tr_TR').format(value)} TL';

class CartItem {
  Map<String, dynamic> product;
  int quantity;

  CartItem(this.product, this.quantity);

  int get productId => product['id'] as int;
  double get unitPrice => (product['price'] as num).toDouble();
  double get lineTotal => unitPrice * quantity;

  /// Stok sınırsızsa (null) sipariş başına en fazla 99 adet
  int get maxQuantity {
    final stock = product['stock'];
    return stock is int ? stock.clamp(0, 99) : 99;
  }
}

/// Mağaza sepeti; cihazda saklanır.
class CartService extends ChangeNotifier {
  static const String _storageKey = 'shop_cart';

  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.fold(0, (sum, i) => sum + i.quantity);
  double get total => _items.fold(0.0, (sum, i) => sum + i.lineTotal);

  CartService() {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      for (final entry in json.decode(raw) as List) {
        _items.add(CartItem(
          Map<String, dynamic>.from(entry['product']),
          entry['quantity'] as int,
        ));
      }
      notifyListeners();
    } catch (e) {
      print('Error loading cart: $e');
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        json.encode([
          for (final i in _items)
            {'product': i.product, 'quantity': i.quantity},
        ]),
      );
    } catch (e) {
      print('Error saving cart: $e');
    }
  }

  int quantityOf(int productId) {
    for (final i in _items) {
      if (i.productId == productId) return i.quantity;
    }
    return 0;
  }

  /// Ürünün sepetteki adedini ayarlar; 0 ürünü sepetten çıkarır.
  /// Stok sınırına takılırsa false döner.
  bool setQuantity(Map<String, dynamic> product, int quantity) {
    final id = product['id'] as int;
    final index = _items.indexWhere((i) => i.productId == id);
    final item = index >= 0 ? _items[index] : CartItem(product, 0);
    item.product = product;
    final allowed = quantity.clamp(0, item.maxQuantity);
    if (allowed <= 0) {
      if (index >= 0) _items.removeAt(index);
    } else {
      item.quantity = allowed;
      if (index < 0) _items.add(item);
    }
    notifyListeners();
    _save();
    return allowed == quantity;
  }

  /// Sepeti güncel ürün listesiyle eşitler: fiyat/stok yenilenir,
  /// satıştan kalkan veya tükenen ürünler çıkarılır.
  void syncWithProducts(List<Map<String, dynamic>> products) {
    final byId = {for (final p in products) p['id']: p};
    var changed = false;
    _items.removeWhere((item) {
      final fresh = byId[item.productId];
      if (fresh == null || fresh['in_stock'] != true) {
        changed = true;
        return true;
      }
      if (fresh['price'] != item.product['price'] ||
          fresh['stock'] != item.product['stock']) {
        changed = true;
      }
      item.product = fresh;
      if (item.quantity > item.maxQuantity) {
        item.quantity = item.maxQuantity;
        changed = true;
      }
      return false;
    });
    if (changed) {
      notifyListeners();
      _save();
    }
  }

  void clear() {
    _items.clear();
    notifyListeners();
    _save();
  }
}
