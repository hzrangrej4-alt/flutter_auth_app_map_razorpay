import 'package:flutter/foundation.dart';
import '../models/restaurant.dart';
import 'session.dart';

class CartItem {
  final Restaurant restaurant;
  final MenuItem item;
  int quantity;

  CartItem({required this.restaurant, required this.item, this.quantity = 1});

  double get subtotal => item.price * quantity;
}

/// Global Cart manager for Swiggy/Zomato style order workflow.
/// Supports items from multiple restaurants in a single cart.
/// Each cart item is keyed by "restaurantId_itemId".
class CartService extends ChangeNotifier {
  static final CartService instance = CartService._internal();
  CartService._internal();

  final Map<String, CartItem> _items = {};
  String _appliedCoupon = '';
  double _discountAmount = 0.0;
  String _deliveryAddress = 'Flat 204, Green Heights';
  String _deliveryInstructions = '';
  double? _deliveryLat;
  double? _deliveryLng;

  String get appliedCoupon => _appliedCoupon;
  double get discountAmount => _discountAmount;
  String get deliveryAddress => _deliveryAddress;
  String get deliveryInstructions => _deliveryInstructions;
  double? get deliveryLat => _deliveryLat;
  double? get deliveryLng => _deliveryLng;

  int get totalItemCount => _items.values.fold(0, (sum, i) => sum + i.quantity);

  Map<String, CartItem> get items => _items;

  double get itemTotal => _items.values.fold(0.0, (sum, i) => sum + i.subtotal);

  double get deliveryFee {
    // Use the delivery fee of the first restaurant group (uniform across cart items)
    if (_items.isEmpty) return 0.0;
    final first = _items.values.first.restaurant.deliveryFee;
    return itemTotal > 199 ? 0.0 : first;
  }

  double get taxesAndGovtCharges => itemTotal * 0.05; // 5% GST

  double get grandTotal {
    if (itemTotal == 0) return 0.0;
    final total = itemTotal + deliveryFee + taxesAndGovtCharges - _discountAmount;
    return total > 0 ? total : 0.0;
  }

  /// Returns unique restaurant IDs in the cart (for grouping orders).
  List<String> get restaurantIds => _items.values.map((i) => i.restaurant.id).toSet().toList();

  /// Picks a saved/typed address. Coordinates come from Session if it was chosen on the map.
  void setDeliveryAddress(String address) {
    _deliveryAddress = address;
    final c = Session.coordsFor(address);
    _deliveryLat = c?[0];
    _deliveryLng = c?[1];
    notifyListeners();
  }

  /// Sets an address together with its map coordinates.
  void setDeliveryLocation(String address, double lat, double lng) {
    _deliveryAddress = address;
    _deliveryLat = lat;
    _deliveryLng = lng;
    notifyListeners();
  }

  void setDeliveryInstructions(String instructions) {
    _deliveryInstructions = instructions;
    notifyListeners();
  }

  int getItemQuantity(String itemId) {
    return _items[itemId]?.quantity ?? 0;
  }

  bool addItem(Restaurant restaurant, MenuItem item) {
    final itemKey = '${restaurant.id}_${item.id}';
    if (!_items.containsKey(itemKey)) {
      _items[itemKey] = CartItem(restaurant: restaurant, item: item, quantity: 1);
    } else {
      _items[itemKey]!.quantity += 1;
    }
    _recalculateDiscount();
    notifyListeners();
    return true;
  }

  void removeItem(MenuItem item) {
    // Find the key that matches this item's restaurant and ID
    String? itemKey;
    for (final entry in _items.entries) {
      if (entry.value.item.id == item.id && entry.value.restaurant.id == item.id) {
        itemKey = entry.key;
        break;
      }
    }
    if (itemKey == null || itemKey.isEmpty) return;

    if (_items[itemKey]!.quantity > 1) {
      _items[itemKey]!.quantity -= 1;
    } else {
      _items.remove(itemKey);
      if (_items.isEmpty) {
        _appliedCoupon = '';
        _discountAmount = 0.0;
      }
    }
    _recalculateDiscount();
    notifyListeners();
  }

  void applyCoupon(String code) {
    _appliedCoupon = code.toUpperCase();
    _recalculateDiscount();
    notifyListeners();
  }

  void removeCoupon() {
    _appliedCoupon = '';
    _discountAmount = 0.0;
    notifyListeners();
  }

  void _recalculateDiscount() {
    if (_appliedCoupon == 'WELCOME50') {
      _discountAmount = (itemTotal * 0.50).clamp(0.0, 100.0);
    } else if (_appliedCoupon == 'NEW20') {
      _discountAmount = (itemTotal * 0.20).clamp(0.0, 80.0);
    } else if (_appliedCoupon == 'TASTY10') {
      _discountAmount = (itemTotal * 0.10).clamp(0.0, 50.0);
    } else {
      _discountAmount = 0.0;
    }
  }

  void clearCart() {
    _items.clear();
    _appliedCoupon = '';
    _discountAmount = 0.0;
    notifyListeners();
  }
}
