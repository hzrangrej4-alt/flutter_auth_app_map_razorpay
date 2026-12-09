import 'package:flutter/material.dart';
import '../data/delivery_data.dart';
import '../models/restaurant.dart';
import '../services/cart_service.dart';
import '../services/favorites_service.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_card.dart';
import 'checkout_screen.dart';
import 'restaurant_detail_screen.dart';
import 'search_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  String _selectedCategory = 'All';
  bool _vegOnly = false;

  List<Restaurant> get _filteredRestaurants {
    return popularRestaurants.where((r) {
      final matchesCategory = _selectedCategory == 'All' ||
          r.cuisines.toLowerCase().contains(_selectedCategory.toLowerCase());
      final matchesVeg = !_vegOnly || r.isPureVeg;
      return matchesCategory && matchesVeg;
    }).toList();
  }

  void _showAddressPicker() {
    final addresses = Session.savedAddresses;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Delivery Location',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 12),
            ...addresses.map(
              (addr) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_rounded,
                    color: AppColors.primary),
                title: Text(addr,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w600)),
                trailing: CartService.instance.deliveryAddress == addr
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.primary)
                    : null,
                onTap: () {
                  CartService.instance.setDeliveryAddress(addr);
                  Navigator.pop(ctx);
                  setState(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                // Swiggy/Zomato Top Header Bar with Delivery Address Dropdown
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on_rounded,
                            color: AppColors.primary, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: InkWell(
                            onTap: _showAddressPicker,
                            borderRadius: BorderRadius.circular(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Text('DELIVER TO',
                                        style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.primaryDark,
                                            letterSpacing: 0.5)),
                                    SizedBox(width: 3),
                                    Icon(Icons.keyboard_arrow_down_rounded,
                                        size: 16, color: AppColors.primaryDark),
                                  ],
                                ),
                                Text(
                                  CartService.instance.deliveryAddress,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.search_rounded,
                              size: 24, color: AppColors.textDark),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const SearchScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Offer Promotional Banners
                SliverToBoxAdapter(
                  child: Container(
                    height: 52,
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFC8019), Color(0xFFFF9E40)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.stars_rounded,
                            color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            promoBanners[0],
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Cuisine Circle Bubbles
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 12, 16, 10),
                        child: Text("WHAT'S ON YOUR MIND?",
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: AppColors.textDark)),
                      ),
                      SizedBox(
                        height: 90,
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          scrollDirection: Axis.horizontal,
                          itemCount: deliveryCategories.length,
                          itemBuilder: (context, i) {
                            final cat = deliveryCategories[i];
                            final isSelected = _selectedCategory == cat['name'];
                            return InkWell(
                              onTap: () => setState(() {
                                _selectedCategory =
                                    isSelected ? 'All' : cat['name']!;
                              }),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 58,
                                      height: 58,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFFFFF3E6)
                                            : AppColors.inputFill,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primary
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(cat['icon']!,
                                            style:
                                                const TextStyle(fontSize: 26)),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      cat['name']!,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? AppColors.primary
                                            : AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Filter & Sort Bar (Veg Only switch)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Row(
                      children: [
                        Text(
                          '${_filteredRestaurants.length} RESTAURANTS DELIVERING',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textMuted,
                              letterSpacing: 0.5),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => setState(() => _vegOnly = !_vegOnly),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: _vegOnly
                                  ? const Color(0xFF2FAE60)
                                      .withValues(alpha: 0.15)
                                  : AppColors.inputFill,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: _vegOnly
                                      ? const Color(0xFF2FAE60)
                                      : Colors.transparent),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.circle,
                                    size: 10,
                                    color: _vegOnly
                                        ? const Color(0xFF2FAE60)
                                        : Colors.grey),
                                const SizedBox(width: 4),
                                Text(
                                  'Veg Only',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _vegOnly
                                        ? const Color(0xFF2FAE60)
                                        : AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Restaurant Cards List
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                  sliver: SliverList.builder(
                    itemCount: _filteredRestaurants.length,
                    itemBuilder: (context, i) {
                      final restaurant = _filteredRestaurants[i];
                      return RestaurantCard(
                        restaurant: restaurant,
                        onTap: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => RestaurantDetailScreen(
                                  restaurant: restaurant),
                            ),
                          );
                          setState(() {});
                        },
                        onFavoriteToggle: () async {
                          await FavoritesService.toggleFavoriteRestaurant(
                              restaurant.id);
                          restaurant.isFavorite =
                              FavoritesService.isFavoriteRestaurant(
                                  restaurant.id);
                          setState(() {});
                        },
                      );
                    },
                  ),
                ),
              ],
            ),

            // Persistent Floating Cart Pill (Swiggy / Zomato style)
            ListenableBuilder(
              listenable: CartService.instance,
              builder: (context, _) {
                final cart = CartService.instance;
                if (cart.totalItemCount == 0) return const SizedBox.shrink();

                return Positioned(
                  bottom: 14,
                  left: 16,
                  right: 16,
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CheckoutScreen()),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(
                            0xFF267E3E), // Green cart bar like Swiggy
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${cart.totalItemCount} ITEM${cart.totalItemCount > 1 ? 'S' : ''}',
                                style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '₹${cart.itemTotal.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900),
                              ),
                            ],
                          ),
                          const Spacer(),
                          const Text(
                            'VIEW CART',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.arrow_forward_rounded,
                              color: Colors.white, size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
