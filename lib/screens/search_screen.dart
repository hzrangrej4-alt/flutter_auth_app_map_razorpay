import 'package:flutter/material.dart';
import '../data/delivery_data.dart';
import '../models/restaurant.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_card.dart';
import 'restaurant_detail_screen.dart';

/// Real-time search across restaurant name, cuisines, and area.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Restaurant> get _results {
    if (_query.trim().isEmpty) return [];
    final q = _query.toLowerCase();
    return popularRestaurants.where((r) {
      return r.name.toLowerCase().contains(q) ||
          r.cuisines.toLowerCase().contains(q) ||
          r.area.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: AppColors.inputFill,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              autofocus: true,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText: 'Search restaurants, cuisines, areas...',
                                hintStyle: TextStyle(fontSize: 13.5, color: AppColors.textMuted),
                              ),
                            ),
                          ),
                          if (_query.isNotEmpty)
                            InkWell(
                              onTap: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                              child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _query.trim().isEmpty
                  ? const _SearchHint()
                  : _results.isEmpty
                      ? const _NoResults()
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          itemCount: _results.length,
                          itemBuilder: (context, i) {
                            final restaurant = _results[i];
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
                                restaurant.isFavorite = FavoritesService.isFavoriteRestaurant(restaurant.id);
                                setState(() {});
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchHint extends StatelessWidget {
  const _SearchHint();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_rounded, size: 44, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          const Text('Search for restaurants', style: TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
        ],
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.ramen_dining_outlined, size: 44, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          const Text('No restaurants found', style: TextStyle(color: AppColors.textMuted, fontSize: 13.5)),
        ],
      ),
    );
  }
}
