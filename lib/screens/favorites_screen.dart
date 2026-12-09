import 'package:flutter/material.dart';
import '../data/delivery_data.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_card.dart';
import 'restaurant_detail_screen.dart';

/// Shows restaurants the student has marked as favorites, backed by persistent local storage.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  Widget build(BuildContext context) {
    final favRestaurants = popularRestaurants.where((r) => FavoritesService.isFavoriteRestaurant(r.id)).toList();

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('Favorites', style: AppTextStyles.heading),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Text('Restaurants you\'ve saved for quick access', style: AppTextStyles.subheading),
          ),
          Expanded(
            child: favRestaurants.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.favorite_border_rounded, size: 44, color: Colors.grey.shade300),
                        const SizedBox(height: 12),
                        const Text('No favorites yet', style: TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
                        const SizedBox(height: 4),
                        Text('Tap the heart on any restaurant to save it',
                            style: TextStyle(color: Colors.grey.shade400, fontSize: 12)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: favRestaurants.length,
                    itemBuilder: (context, i) {
                      final restaurant = favRestaurants[i];
                      return RestaurantCard(
                        restaurant: restaurant,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RestaurantDetailScreen(restaurant: restaurant),
                            ),
                          );
                        },
                        onFavoriteToggle: () async {
                          await FavoritesService.toggleFavoriteRestaurant(restaurant.id);
                          setState(() {});
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
