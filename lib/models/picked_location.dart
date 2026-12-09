/// A delivery location chosen on the map: a readable address plus coordinates.
class PickedLocation {
  final String address;
  final double lat;
  final double lng;

  const PickedLocation({required this.address, required this.lat, required this.lng});
}
