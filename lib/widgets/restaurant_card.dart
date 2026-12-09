import 'package:flutter/material.dart';
import '../models/restaurant.dart';
import '../theme/app_theme.dart';

class RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final VoidCallback onTap;
  final VoidCallback onFavoriteToggle;

  const RestaurantCard({
    super.key,
    required this.restaurant,
    required this.onTap,
    required this.onFavoriteToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Visual Header with Image Placeholder / Offer banner
              Stack(
                children: [
                  Container(
                    height: 145,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.85),
                          AppColors.secondary.withValues(alpha: 0.95),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      image: restaurant.imageUrl.isEmpty
                          ? null
                          : DecorationImage(
                              image: NetworkImage(restaurant.imageUrl),
                              fit: BoxFit.cover,
                              onError: (_, __) {},
                            ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: restaurant.imageUrl.isNotEmpty
                        ? null
                        : Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.restaurant_rounded, size: 48, color: Colors.white),
                                const SizedBox(height: 6),
                                Text(
                                  restaurant.cuisines.split(',').first,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  // Favorite Heart
                  Positioned(
                    top: 10,
                    right: 10,
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      radius: 17,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          restaurant.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          size: 19,
                          color: restaurant.isFavorite ? AppColors.error : AppColors.textMuted,
                        ),
                        onPressed: onFavoriteToggle,
                      ),
                    ),
                  ),
                  // Pure Veg badge if applicable
                  if (restaurant.isPureVeg)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2FAE60),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.eco_rounded, size: 12, color: Colors.white),
                            SizedBox(width: 4),
                            Text('PURE VEG', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  // Swiggy/Zomato style offer bottom tag overlay
                  if (restaurant.hasOffer)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.75),
                              Colors.transparent,
                            ],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.discount_rounded, size: 14, color: Color(0xFFFFD54F)),
                            const SizedBox(width: 6),
                            Text(
                              restaurant.offerText.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11.5,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              // Body Info
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                restaurant.name,
                                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.textDark),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                restaurant.cuisines,
                                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Rating Chip
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF267E3E),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Text(
                                '${restaurant.rating}',
                                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(width: 2),
                              const Icon(Icons.star_rounded, size: 13, color: Colors.white),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    // Delivery Details footer
                    Row(
                      children: [
                        const Icon(Icons.delivery_dining_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 4),
                        Text(
                          '${restaurant.deliveryTimeMinutes} mins',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                        ),
                        const Text(' • ', style: TextStyle(color: AppColors.textMuted)),
                        Text(
                          '${restaurant.distanceKm} km',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        const Spacer(),
                        Text(
                          restaurant.deliveryFee == 0
                              ? 'FREE DELIVERY'
                              : '₹${restaurant.deliveryFee.toStringAsFixed(0)} delivery',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: restaurant.deliveryFee == 0 ? const Color(0xFF2FAE60) : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

