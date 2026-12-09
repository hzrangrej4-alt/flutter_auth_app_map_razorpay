import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import '../config.dart';
import '../data/delivery_data.dart';
import '../models/restaurant.dart';

class ApiResult {
  final bool ok;
  final String message;
  final bool needsVerification;
  final Map<String, dynamic> data;

  const ApiResult({
    required this.ok,
    this.message = '',
    this.needsVerification = false,
    this.data = const {},
  });
}

/// Communicates with Google Apps Script web app backed by Google Sheets.
class ApiService {
  static const _timeout = Duration(seconds: 25);

  static bool get _configured => !kApiUrl.contains('PASTE_YOUR');

  static const _notConfigured = ApiResult(
    ok: false,
    message: 'Backend URL not set. Add your Apps Script URL in lib/config.dart',
  );

  static Future<Map<String, dynamic>> _send(http.Request request) async {
    final client = http.Client();
    try {
      if (!kIsWeb) request.followRedirects = false;
      final streamed = await client.send(request).timeout(_timeout);
      var response = await http.Response.fromStream(streamed);
      var hops = 0;
      while (response.statusCode >= 300 && response.statusCode < 400 && hops < 5) {
        final location = response.headers['location'];
        if (location == null) break;
        response = await client.get(Uri.parse(location)).timeout(_timeout);
        hops++;
      }
      return jsonDecode(response.body) as Map<String, dynamic>;
    } finally {
      client.close();
    }
  }

  static String _describe(Object e) {
    // ignore: avoid_print
    print('API error: $e');
    final text = e.toString();
    if (e is TimeoutException) {
      return 'The server took too long to respond. Please try again.';
    }
    if (e is FormatException) {
      return 'The server did not send valid data. In Apps Script, check that the Web app '
          'is deployed with access set to "Anyone" and that lib/config.dart uses the URL ending in /exec.';
    }
    if (text.contains('SocketException') || text.contains('Failed host lookup')) {
      return 'No internet connection on this device. Check Wi-Fi or mobile data.';
    }
    return 'Request failed: $text';
  }

  static Future<ApiResult> _post(Map<String, dynamic> payload) async {
    if (!_configured) return _notConfigured;
    try {
      final req = http.Request('POST', Uri.parse(kApiUrl))
        ..headers['Content-Type'] = 'text/plain;charset=utf-8'
        ..body = jsonEncode(payload);
      final json = await _send(req);
      return ApiResult(
        ok: json['ok'] == true,
        message: (json['error'] ?? json['message'] ?? '').toString(),
        needsVerification: json['needsVerification'] == true,
        data: json,
      );
    } catch (e) {
      return ApiResult(ok: false, message: _describe(e));
    }
  }

  // ---- Auth Endpoints ----

  static Future<ApiResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) =>
      _post({
        'action': 'register',
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
      });

  static Future<ApiResult> verifyOtp({required String email, required String code}) =>
      _post({'action': 'verifyOtp', 'email': email, 'code': code});

  static Future<ApiResult> resendOtp({required String email}) =>
      _post({'action': 'resendOtp', 'email': email});

  static Future<ApiResult> login({required String email, required String password}) =>
      _post({'action': 'login', 'email': email, 'password': password});

  static Future<ApiResult> forgotPassword(String email) =>
      _post({'action': 'forgotPassword', 'email': email});

  static Future<ApiResult> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _post({
        'action': 'resetPassword',
        'email': email,
        'code': code,
        'newPassword': newPassword,
      });

  static Future<ApiResult> updateProfile({
    required String email,
    required String name,
    required String phone,
  }) =>
      _post({
        'action': 'updateProfile',
        'email': email,
        'name': name,
        'phone': phone,
      });

  static Future<ApiResult> sendEmailUpdateOtp({
    required String oldEmail,
    required String newEmail,
  }) =>
      _post({
        'action': 'sendEmailUpdateOtp',
        'oldEmail': oldEmail,
        'newEmail': newEmail,
      });

  static Future<ApiResult> updateEmail({
    required String oldEmail,
    required String newEmail,
    required String code,
  }) =>
      _post({
        'action': 'updateEmail',
        'oldEmail': oldEmail,
        'newEmail': newEmail,
        'code': code,
      });

  static Future<ApiResult> requestPasswordOtp(String email) =>
      _post({'action': 'requestPasswordOtp', 'userEmail': email});

  static Future<ApiResult> changePassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _post({
        'action': 'changePassword',
        'userEmail': email,
        'code': code,
        'newPassword': newPassword,
      });

  static Future<ApiResult> cancelOrder({
    required String userEmail,
    required String orderId,
  }) => _post({'action': 'cancelOrder', 'userEmail': userEmail, 'orderId': orderId});

  // Favorites
  static Future<ApiResult> getFavorites(String email) async {
    if (!_configured) return _notConfigured;
    try {
      final req = http.Request('GET', Uri.parse('$kApiUrl?action=favorites&email=${Uri.encodeComponent(email)}'));
      final json = await _send(req);
      if (json['ok'] == true && json['favorites'] is List) {
        return ApiResult(ok: true, data: {'favorites': json['favorites']});
      }
      return ApiResult(ok: false, message: (json['error'] ?? 'Failed to load favorites').toString());
    } catch (e) {
      return ApiResult(ok: false, message: _describe(e));
    }
  }

  static Future<ApiResult> addFavorite({
    required String userEmail,
    required String restaurantId,
  }) => _post({'action': 'addFavorite', 'userEmail': userEmail, 'restaurantId': restaurantId});

  static Future<ApiResult> removeFavorite({
    required String userEmail,
    required String restaurantId,
  }) => _post({'action': 'removeFavorite', 'userEmail': userEmail, 'restaurantId': restaurantId});

  // User Location
  static Future<ApiResult> getUserLocation(String email) async {
    if (!_configured) return _notConfigured;
    try {
      final req = http.Request('GET', Uri.parse('$kApiUrl?action=userLocation&email=${Uri.encodeComponent(email)}'));
      final json = await _send(req);
      if (json['ok'] == true && json['location'] is Map) {
        return ApiResult(ok: true, data: {'location': json['location']});
      }
      return ApiResult(ok: false, message: (json['error'] ?? 'Failed to load location').toString());
    } catch (e) {
      return ApiResult(ok: false, message: _describe(e));
    }
  }

  static Future<ApiResult> updateLocation({
    required String userEmail,
    required double lat,
    required double lng,
  }) => _post({'action': 'updateLocation', 'userEmail': userEmail, 'lat': lat, 'lng': lng});

  // ---- Orders Endpoints ----

  /// Step 1 of an online payment: the backend prices the cart from the sheet
  /// and creates a Razorpay order. Returns keyId, razorpayOrderId, amountPaise.
  static Future<ApiResult> createPaymentOrder({
    required String userEmail,
    required String restaurantId,
    required List<Map<String, dynamic>> lines, // [{id, qty}]
    required String coupon,
  }) =>
      _post({
        'action': 'createPaymentOrder',
        'userEmail': userEmail,
        'restaurantId': restaurantId,
        'lines': lines,
        'coupon': coupon,
      });

  /// Saves the order. For paymentMethod 'Razorpay' the backend verifies the
  /// signature and ignores the client's items/total (it uses what it priced).
  static Future<ApiResult> createOrder({
    required String userEmail,
    required String restaurantName,
    required List<Map<String, dynamic>> items,
    required double total,
    required String address,
    required String paymentMethod, // 'COD' or 'Razorpay'
    required String pickupCode,
    double? lat,
    double? lng,
    String razorpayOrderId = '',
    String razorpayPaymentId = '',
    String razorpaySignature = '',
    String orderNotes = '',
    String riderNotes = '',
  }) =>
      _post({
        'action': 'createOrder',
        'userEmail': userEmail,
        'restaurantName': restaurantName,
        'items': items,
        'total': total,
        'address': address,
        'lat': lat,
        'lng': lng,
        'paymentMethod': paymentMethod,
        'pickupCode': pickupCode,
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
        'orderNotes': orderNotes,
        'riderNotes': riderNotes,
      });

  static Future<List<Map<String, dynamic>>> fetchUserOrders(String email) async {
    if (!_configured) return [];
    try {
      final req = http.Request('GET', Uri.parse('$kApiUrl?action=userOrders&email=${Uri.encodeComponent(email)}'));
      final json = await _send(req);
      if (json['ok'] == true && json['orders'] is List) {
        return (json['orders'] as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  // ---- Restaurant & Menu Endpoints ----

  static Future<ApiResult> fetchRestaurants() async {
    if (!_configured) return _notConfigured;
    try {
      final req = http.Request('GET', Uri.parse('$kApiUrl?action=restaurants'));
      final json = await _send(req);
      if (json['ok'] != true) {
        return ApiResult(ok: false, message: (json['error'] ?? 'Could not load restaurants').toString());
      }
      final rows = (json['restaurants'] as List).cast<Map<String, dynamic>>();
      if (rows.isEmpty) {
        return const ApiResult(ok: false, message: 'No restaurants in the sheet');
      }

      final parsed = rows.map(_restaurantFromRow).toList();
      popularRestaurants
        ..clear()
        ..addAll(parsed);

      return const ApiResult(ok: true);
    } catch (e) {
      return ApiResult(ok: false, message: _describe(e));
    }
  }

  static double _num(dynamic v, [double fallback = 0]) =>
      double.tryParse(v.toString()) ?? fallback;

  static bool _bool(dynamic v) => v.toString().toLowerCase() == 'true';

  /// Parses menu cell format: itemId|name|price|veg/nonveg|category|description ; ...
  static List<MenuItem> _parseMenu(dynamic v) {
    final items = <MenuItem>[];
    for (final part in v.toString().split(';')) {
      final f = part.split('|');
      if (f.length < 3 || f[1].trim().isEmpty) continue;
      items.add(MenuItem(
        id: f[0].trim(),
        name: f[1].trim(),
        price: _num(f[2]),
        isVeg: f[3].trim().toLowerCase() != 'nonveg',
        category: f.length > 4 ? f[4].trim() : 'Main Course',
        description: f.length > 5 ? f[5].trim() : '',
        imageUrl: f.length > 6 ? f[6].trim() : '',
      ));
    }
    return items;
  }

  static Restaurant _restaurantFromRow(Map<String, dynamic> r) {
    return Restaurant(
      id: r['id'].toString(),
      name: r['name'].toString(),
      cuisines: r['cuisines'].toString(),
      area: r['area'].toString(),
      distanceKm: _num(r['distanceKm']),
      deliveryTimeMinutes: _num(r['deliveryTimeMinutes'], 25).round(),
      rating: _num(r['rating'], 4.3),
      ratingCount: _num(r['ratingCount'], 100).round(),
      avgCostForTwo: _num(r['avgCostForTwo'], 300),
      deliveryFee: _num(r['deliveryFee'], 25),
      hasOffer: _bool(r['hasOffer']),
      offerText: r['offerText'].toString(),
      isPureVeg: _bool(r['isPureVeg']),
      imageUrl: (r['imageUrl'] ?? '').toString(),
      menu: _parseMenu(r['menu']),
      reviews: const [],
    );
  }
}
