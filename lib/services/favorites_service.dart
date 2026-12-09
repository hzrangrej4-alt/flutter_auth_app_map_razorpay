import 'package:shared_preferences/shared_preferences.dart';
import '../data/delivery_data.dart';

/// Manages persistent saved favorites on the device (restaurants only).
class FavoritesService {
  static const String _keyFavorites = 'hb_saved_favorites';
  static final Set<String> _favoriteRestaurantIds = {};

  static Set<String> get favoriteRestaurantIds =>
      Set.unmodifiable(_favoriteRestaurantIds);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_keyFavorites) ?? [];
      _favoriteRestaurantIds.clear();
      _favoriteRestaurantIds.addAll(list);

      // Synchronize in-memory restaurant models
      for (final r in popularRestaurants) {
        r.isFavorite = _favoriteRestaurantIds.contains(r.id);
      }
    } catch (_) {}
  }

  static bool isFavoriteRestaurant(String restaurantId) =>
      _favoriteRestaurantIds.contains(restaurantId);

  static Future<void> toggleFavoriteRestaurant(String restaurantId) async {
    if (_favoriteRestaurantIds.contains(restaurantId)) {
      _favoriteRestaurantIds.remove(restaurantId);
    } else {
      _favoriteRestaurantIds.add(restaurantId);
    }
    await _save();

    // Keep in-memory models in sync
    for (final r in popularRestaurants) {
      if (r.id == restaurantId) {
        r.isFavorite = _favoriteRestaurantIds.contains(restaurantId);
      }
    }
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyFavorites, _favoriteRestaurantIds.toList());
    } catch (_) {}
  }
}