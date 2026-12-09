import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Comprehensive User Session & Account Profile Manager.
class Session {
  static const String _keyName = 'hb_user_name';
  static const String _keyEmail = 'hb_user_email';
  static const String _keyPhone = 'hb_user_phone';
  static const String _keyDefaultAddress = 'hb_user_default_address';
  static const String _keySavedAddresses = 'hb_user_saved_addresses';
  static const String _keyAddressCoords = 'hb_user_address_coords';

  static String name = '';
  static String email = '';
  static String phone = '';
  static String defaultAddress = 'Flat 204, Green Heights';
  static List<String> savedAddresses = [
    'Flat 204, Green Heights',
    'Sector 14, Main Road',
    'Downtown Business Hub, 3rd Floor',
  ];

  /// address text -> [lat, lng] for addresses chosen on the map.
  static Map<String, List<double>> addressCoords = {};

  /// Coordinates saved for [address], or null for typed-in addresses.
  static List<double>? coordsFor(String address) => addressCoords[address];

  static bool get isSignedIn => email.isNotEmpty;

  static String get firstName {
    final n = name.trim();
    return n.isEmpty ? 'Foodie' : n.split(' ').first;
  }

  static String get initial =>
      name.trim().isEmpty ? 'U' : name.trim()[0].toUpperCase();

  /// Loads saved user session from local storage on app start.
  static Future<bool> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      name = prefs.getString(_keyName) ?? '';
      email = prefs.getString(_keyEmail) ?? '';
      phone = prefs.getString(_keyPhone) ?? '';
      defaultAddress = prefs.getString(_keyDefaultAddress) ?? 'Flat 204, Green Heights';
      final addrs = prefs.getStringList(_keySavedAddresses);
      if (addrs != null && addrs.isNotEmpty) {
        savedAddresses = addrs;
      }
      final coords = prefs.getString(_keyAddressCoords);
      if (coords != null && coords.isNotEmpty) {
        final decoded = jsonDecode(coords) as Map<String, dynamic>;
        addressCoords = decoded.map(
          (k, v) => MapEntry(k, (v as List).map((n) => (n as num).toDouble()).toList()),
        );
      }
      return isSignedIn;
    } catch (_) {
      return false;
    }
  }

  /// Sets session in memory and writes to persistent storage.
  static Future<void> set({
    required String name,
    required String email,
    String phone = '',
    String college = '',
  }) async {
    Session.name = name;
    Session.email = email;
    Session.phone = phone;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyName, name);
      await prefs.setString(_keyEmail, email);
      await prefs.setString(_keyPhone, phone);
      await prefs.setString(_keyDefaultAddress, Session.defaultAddress);
      await prefs.setStringList(_keySavedAddresses, Session.savedAddresses);
    } catch (_) {}
  }

  /// Updates profile details.
  static Future<void> updateProfile({
    required String name,
    required String phone,
    String college = '',
  }) async {
    Session.name = name;
    Session.phone = phone;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyName, name);
      await prefs.setString(_keyPhone, phone);
    } catch (_) {}
  }

  /// Adds a new delivery address.
  /// Pass [lat]/[lng] when the address was picked on the map.
  static Future<void> addAddress(String newAddress, {double? lat, double? lng}) async {
    if (lat != null && lng != null) addressCoords[newAddress] = [lat, lng];
    if (!savedAddresses.contains(newAddress)) {
      savedAddresses.insert(0, newAddress);
    }
    defaultAddress = newAddress;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keySavedAddresses, savedAddresses);
      await prefs.setString(_keyDefaultAddress, defaultAddress);
      await prefs.setString(_keyAddressCoords, jsonEncode(addressCoords));
    } catch (_) {}
  }

  /// Removes an address.
  static Future<void> removeAddress(String address) async {
    savedAddresses.remove(address);
    addressCoords.remove(address);
    if (defaultAddress == address && savedAddresses.isNotEmpty) {
      defaultAddress = savedAddresses.first;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keySavedAddresses, savedAddresses);
      await prefs.setString(_keyDefaultAddress, defaultAddress);
      await prefs.setString(_keyAddressCoords, jsonEncode(addressCoords));
    } catch (_) {}
  }

  /// Clears session in memory and deletes persistent storage.
  static Future<void> clear() async {
    name = '';
    email = '';
    phone = '';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyName);
      await prefs.remove(_keyEmail);
      await prefs.remove(_keyPhone);
    } catch (_) {}
  }
}
