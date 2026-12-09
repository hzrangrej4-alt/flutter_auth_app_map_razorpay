import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class OrderItem {
  final String name;
  final double price;
  final int quantity;

  const OrderItem({
    required this.name,
    required this.price,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'quantity': quantity,
      };

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        name: json['name'] as String,
        price: (json['price'] as num).toDouble(),
        quantity: (json['quantity'] as num).toInt(),
      );
}

class StudentOrder {
  final String id;
  final String restaurantId; // NEW: which restaurant this order belongs to
  final String stallName;
  final String stallLocation;
  final List<OrderItem> items;
  final double total;
  final String pickupTimeWindow;
  final String pickupCode;
  final DateTime createdAt;
  final double? lat; // delivery coordinates (null for typed-in addresses)
  final double? lng;
  String status; // 'Preparing', 'Ready for Pickup', 'Completed', 'Cancelled'
  final String orderNotes;   // note for the restaurant
  final String riderNotes;   // note for the delivery partner

  StudentOrder({
    required this.id,
    required this.restaurantId,
    required this.stallName,
    required this.stallLocation,
    required this.items,
    required this.total,
    required this.pickupTimeWindow,
    required this.pickupCode,
    required this.createdAt,
    this.lat,
    this.lng,
    this.status = 'Preparing',
    this.orderNotes = '',
    this.riderNotes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'restaurantId': restaurantId,
        'stallName': stallName,
        'stallLocation': stallLocation,
        'items': items.map((i) => i.toJson()).toList(),
        'total': total,
        'pickupTimeWindow': pickupTimeWindow,
        'pickupCode': pickupCode,
        'createdAt': createdAt.toIso8601String(),
        'lat': lat,
        'lng': lng,
        'status': status,
        'orderNotes': orderNotes,
        'riderNotes': riderNotes,
      };

  factory StudentOrder.fromJson(Map<String, dynamic> json) => StudentOrder(
        id: json['id'] as String,
        restaurantId: json['restaurantId'] as String? ?? '',
        stallName: json['stallName'] as String,
        stallLocation: json['stallLocation'] as String,
        items: (json['items'] as List)
            .map((i) => OrderItem.fromJson(i as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num).toDouble(),
        pickupTimeWindow: json['pickupTimeWindow'] as String,
        pickupCode: json['pickupCode'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        status: (json['status'] as String?) ?? 'Preparing',
        orderNotes: (json['orderNotes'] as String?) ?? '',
        riderNotes: (json['riderNotes'] as String?) ?? '',
      );
}

/// Service managing persistent orders for students locally.
class OrderService {
  static const String _keyOrders = 'hb_student_orders';
  static final List<StudentOrder> _orders = [];

  static List<StudentOrder> get orders => List.unmodifiable(_orders);

  static Future<void> loadOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = prefs.getString(_keyOrders);
      if (data != null && data.isNotEmpty) {
        final decoded = jsonDecode(data) as List;
        _orders.clear();
        for (final item in decoded) {
          _orders.add(StudentOrder.fromJson(item as Map<String, dynamic>));
        }
      }
    } catch (_) {}
  }

  static Future<void> addOrder(StudentOrder order) async {
    _orders.insert(0, order);
    await _save();
  }

  static Future<void> removeOrder(String orderId) async {
    _orders.removeWhere((o) => o.id == orderId);
    await _save();
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_orders.map((o) => o.toJson()).toList());
      await prefs.setString(_keyOrders, encoded);
    } catch (_) {}
  }
}

