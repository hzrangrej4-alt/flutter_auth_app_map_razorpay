import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../theme/app_theme.dart';

/// Live delivery map: the user's location, the restaurant and the delivery rider.
///
/// Tiles come from OpenStreetMap (no API key needed). The user's position comes
/// from the device GPS; if permission is denied it falls back to [_fallback].
/// The restaurant sheet has no coordinates, so the restaurant is placed a short
/// distance from the user. The rider is simulated: it waits at the restaurant
/// and then moves towards the user as [step] advances.
class DeliveryMap extends StatefulWidget {
  /// 0 placed, 1 preparing, 2 out for delivery, 3 delivered.
  final int step;
  final String restaurantName;

  /// The delivery address picked at checkout. When set, the blue pin is placed
  /// here instead of at the phone's GPS position.
  final LatLng? destination;

  const DeliveryMap({super.key, required this.step, required this.restaurantName, this.destination});

  @override
  State<DeliveryMap> createState() => _DeliveryMapState();
}

class _DeliveryMapState extends State<DeliveryMap> {
  static const LatLng _fallback = LatLng(28.6139, 77.2090); // New Delhi

  LatLng _user = _fallback;
  bool _hasGps = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    if (widget.destination != null) {
      _user = widget.destination!;
      _hasGps = true;
    } else {
      _locate();
    }
  }

  Future<void> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setNote('Turn on location to see your exact position.');
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        _setNote('Location permission denied. Showing an approximate area.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      setState(() {
        _user = LatLng(pos.latitude, pos.longitude);
        _hasGps = true;
        _note = null;
      });
    } catch (_) {
      _setNote('Could not get your location. Showing an approximate area.');
    }
  }

  void _setNote(String text) {
    if (mounted) setState(() => _note = text);
  }

  LatLng get _restaurant => LatLng(_user.latitude + 0.012, _user.longitude + 0.010);

  LatLng _lerp(LatLng a, LatLng b, double t) =>
      LatLng(a.latitude + (b.latitude - a.latitude) * t, a.longitude + (b.longitude - a.longitude) * t);

  double get _riderTarget {
    if (widget.step >= 3) return 1.0;
    if (widget.step == 2) return 0.9;
    return 0.0;
  }

  Widget _pin(IconData icon, Color color) => Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      );

  @override
  Widget build(BuildContext context) {
    final restaurant = _restaurant;
    // Two other riders in the area, shown while the order is being prepared.
    final nearbyRiders = [
      LatLng(_user.latitude + 0.006, _user.longitude - 0.008),
      LatLng(_user.latitude - 0.007, _user.longitude + 0.004),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: 280,
        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade200)),
        child: Stack(
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: _riderTarget),
              duration: Duration(seconds: widget.step >= 3 ? 1 : 7),
              curve: Curves.easeInOut,
              builder: (context, t, _) {
                final rider = _lerp(restaurant, _user, t);
                return FlutterMap(
                  key: ValueKey(_hasGps),
                  options: MapOptions(
                    initialCenter: _lerp(restaurant, _user, 0.5),
                    initialZoom: 14,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.flutter_auth_app',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(points: [restaurant, _user], strokeWidth: 4, color: AppColors.primary.withValues(alpha: 0.7)),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        if (widget.step < 2)
                          for (final r in nearbyRiders)
                            Marker(
                              point: r,
                              width: 30,
                              height: 30,
                              child: _pin(Icons.two_wheeler_rounded, Colors.grey),
                            ),
                        Marker(point: restaurant, width: 40, height: 40, child: _pin(Icons.storefront_rounded, Colors.redAccent)),
                        Marker(point: _user, width: 40, height: 40, child: _pin(Icons.person_pin_circle_rounded, Colors.blue)),
                        Marker(point: rider, width: 44, height: 44, child: _pin(Icons.two_wheeler_rounded, const Color(0xFF2FAE60))),
                      ],
                    ),
                    const RichAttributionWidget(
                      attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                    ),
                  ],
                );
              },
            ),
            if (_note != null)
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.92), borderRadius: BorderRadius.circular(10)),
                  child: Text(_note!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
