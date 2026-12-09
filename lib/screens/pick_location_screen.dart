import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/picked_location.dart';
import '../services/location_service.dart';
import '../theme/app_theme.dart';
import '../widgets/primary_button.dart';

/// Full-screen map to choose a delivery location.
///
/// - Opens on [initial] (or the user's GPS position, or a fallback city).
/// - Drag the map: the pin stays in the centre and the address updates.
/// - The target button jumps to the current GPS position.
/// - The search box finds an area/street by name.
///
/// Pops with a [PickedLocation], or null if the user goes back.
class PickLocationScreen extends StatefulWidget {
  final LatLng? initial;
  const PickLocationScreen({super.key, this.initial});

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  static const LatLng _fallback = LatLng(28.6139, 77.2090); // New Delhi

  final _map = MapController();
  final _search = TextEditingController();
  final _flat = TextEditingController();

  late LatLng _center = widget.initial ?? _fallback;
  String _address = '';
  bool _resolving = false;
  bool _locating = false;
  List<PlaceHit> _hits = [];
  String? _note;
  Timer? _debounce;
  int _geoRequest = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _map.dispose();
    _search.dispose();
    _flat.dispose();
    super.dispose();
  }

  void _onMapReady() {
    if (widget.initial == null) {
      _goToCurrent();
    } else {
      _resolveAddress();
    }
  }

  void _onMoved(MapCamera camera) {
    _center = camera.center;
    _debounce?.cancel();
    // No setState here: this can fire while the map is building.
    _debounce = Timer(const Duration(milliseconds: 600), _resolveAddress);
  }

  Future<void> _resolveAddress() async {
    final request = ++_geoRequest;
    if (mounted) setState(() => _resolving = true);
    final text = await LocationService.reverseGeocode(_center);
    if (!mounted || request != _geoRequest) return; // a newer request replaced this one
    setState(() {
      _resolving = false;
      _address = text ?? '';
    });
  }

  Future<void> _goToCurrent() async {
    setState(() {
      _locating = true;
      _note = null;
    });
    final result = await LocationService.current();
    if (!mounted) return;
    setState(() {
      _locating = false;
      _note = result.ok ? null : result.error;
    });
    if (result.ok) {
      _map.move(result.position!, 17);
    } else if (_address.isEmpty) {
      _resolveAddress(); // still show an address for the fallback centre
    }
  }

  Future<void> _runSearch() async {
    FocusScope.of(context).unfocus();
    final hits = await LocationService.search(_search.text);
    if (!mounted) return;
    setState(() {
      _hits = hits;
      if (hits.isEmpty) _note = 'No places found. Try a nearby landmark or area name.';
    });
  }

  void _choose(PlaceHit hit) {
    setState(() {
      _hits = [];
      _note = null;
    });
    _map.move(hit.position, 17);
  }

  Future<void> _confirm() async {
    // The map moved less than 600 ms ago: fetch the address for the final spot first.
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      await _resolveAddress();
      if (!mounted) return;
    }
    final flat = _flat.text.trim();
    final base = _address.isNotEmpty
        ? _address
        : '${_center.latitude.toStringAsFixed(5)}, ${_center.longitude.toStringAsFixed(5)}';
    Navigator.of(context).pop(PickedLocation(
      address: flat.isEmpty ? base : '$flat, $base',
      lat: _center.latitude,
      lng: _center.longitude,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: AppColors.textDark,
        title: const Text('Select delivery location',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _map,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 16,
                    minZoom: 4,
                    maxZoom: 19,
                    onMapReady: _onMapReady,
                    onPositionChanged: (camera, hasGesture) => _onMoved(camera),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.flutter_auth_app',
                    ),
                    const RichAttributionWidget(
                      attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
                    ),
                  ],
                ),

                // Pin fixed at the centre. The tip of the pin marks the chosen spot.
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 40),
                      child: Icon(Icons.location_pin, size: 46, color: AppColors.primary),
                    ),
                  ),
                ),

                // Search box + results
                Positioned(
                  top: 10,
                  left: 12,
                  right: 12,
                  child: Column(
                    children: [
                      Material(
                        elevation: 3,
                        borderRadius: BorderRadius.circular(14),
                        child: TextField(
                          controller: _search,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _runSearch(),
                          decoration: InputDecoration(
                            hintText: 'Search area, street or landmark',
                            hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                              icon: const Icon(Icons.arrow_forward_rounded),
                              onPressed: _runSearch,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      if (_hits.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
                          ),
                          child: Column(
                            children: _hits
                                .map((h) => ListTile(
                                      dense: true,
                                      leading: const Icon(Icons.place_outlined, size: 20),
                                      title: Text(h.label,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 13)),
                                      onTap: () => _choose(h),
                                    ))
                                .toList(),
                          ),
                        ),
                    ],
                  ),
                ),

                // "Use current location" button
                Positioned(
                  right: 14,
                  bottom: 14,
                  child: FloatingActionButton.extended(
                    heroTag: 'locate_me',
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    onPressed: _locating ? null : _goToCurrent,
                    icon: _locating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded),
                    label: const Text('Use current location',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ),
                ),
              ],
            ),
          ),

          // Address + confirm
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, -3)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_note != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_note!,
                          style: const TextStyle(fontSize: 12, color: AppColors.error, fontWeight: FontWeight.w600)),
                    ),
                  const Text('DELIVERING TO',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                  const SizedBox(height: 4),
                  Text(
                    _resolving
                        ? 'Finding address...'
                        : (_address.isEmpty ? 'Move the map to choose a spot' : _address),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _flat,
                    decoration: InputDecoration(
                      hintText: 'House / flat no., floor, landmark (optional)',
                      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
                      isDense: true,
                      filled: true,
                      fillColor: AppColors.inputFill,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    text: 'CONFIRM LOCATION',
                    onPressed: _resolving ? null : _confirm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
