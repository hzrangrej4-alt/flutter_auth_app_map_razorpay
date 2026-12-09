import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

/// Result of asking the device for its current position.
class LocationResult {
  final LatLng? position;
  final String? error;
  const LocationResult.ok(LatLng this.position) : error = null;
  const LocationResult.fail(String this.error) : position = null;
  bool get ok => position != null;
}

/// One result from an address search.
class PlaceHit {
  final String label;
  final LatLng position;
  const PlaceHit(this.label, this.position);
}

/// GPS + OpenStreetMap geocoding (Nominatim). No API key needed.
///
/// Nominatim's usage policy allows light traffic only (about 1 request/second,
/// identify your app). For a real launch, swap [reverseGeocode] and [search]
/// for a paid geocoder (Google, Mapbox, MapTiler, Geoapify ...).
class LocationService {
  static const _base = 'https://nominatim.openstreetmap.org';
  static const _timeout = Duration(seconds: 10);

  static Map<String, String> get _headers => {
        'Accept-Language': 'en',
        // Browsers refuse to let code set User-Agent, so only send it elsewhere.
        if (!kIsWeb) 'User-Agent': 'HiddenBiteApp/1.0 (food delivery student project)',
      };

  /// Asks for permission if needed and returns the device position.
  static Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.fail('Location is turned off. Turn on GPS and try again.');
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied) {
        return const LocationResult.fail('Location permission was denied.');
      }
      if (perm == LocationPermission.deniedForever) {
        return const LocationResult.fail(
            'Location permission is blocked. Enable it for this app in system settings.');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 15));
      return LocationResult.ok(LatLng(pos.latitude, pos.longitude));
    } on TimeoutException {
      return const LocationResult.fail('Could not get a GPS fix. Try again outdoors or near a window.');
    } catch (_) {
      return const LocationResult.fail('Could not get your location.');
    }
  }

  /// Turns coordinates into a short readable address. Returns null on failure.
  static Future<String?> reverseGeocode(LatLng p) async {
    try {
      final uri = Uri.parse(
          '$_base/reverse?format=jsonv2&zoom=18&lat=${p.latitude}&lon=${p.longitude}');
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final name = json['display_name'];
      if (name is! String || name.isEmpty) return null;
      return _shorten(name);
    } catch (_) {
      return null;
    }
  }

  /// Searches places by text (e.g. "Sector 14 Gurgaon").
  static Future<List<PlaceHit>> search(String query) async {
    final q = query.trim();
    if (q.length < 3) return [];
    try {
      final uri = Uri.parse('$_base/search?format=jsonv2&limit=6&q=${Uri.encodeQueryComponent(q)}');
      final res = await http.get(uri, headers: _headers).timeout(_timeout);
      if (res.statusCode != 200) return [];
      final list = jsonDecode(res.body) as List;
      return list.map((e) {
        final m = e as Map<String, dynamic>;
        return PlaceHit(
          _shorten(m['display_name'].toString()),
          LatLng(double.parse(m['lat'].toString()), double.parse(m['lon'].toString())),
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  /// Keeps the first 4 comma-separated parts so the address fits on one card.
  static String _shorten(String full) {
    final parts = full.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    return parts.take(4).join(', ');
  }
}
