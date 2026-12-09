import 'package:flutter/material.dart';
import '../models/restaurant.dart';
import '../services/cart_service.dart';
import '../theme/app_theme.dart';
import 'checkout_screen.dart';

class RestaurantDetailScreen extends StatefulWidget {
  final Restaurant restaurant;
  const RestaurantDetailScreen({super.key, required this.restaurant});

  @override
  State<RestaurantDetailScreen> createState() => _RestaurantDetailScreenState();
}

class _RestaurantDetailScreenState extends State<RestaurantDetailScreen> {
  String _selectedCategory = 'All';
  bool _vegOnly = false;

  List<String> get _categories {
    final set = <String>{'All'};
    for (final item in widget.restaurant.menu) {
      set.add(item.category);
    }
    return set.toList();
  }

  List<MenuItem> get _filteredMenu {
    return widget.restaurant.menu.where((item) {
      final matchesCat =
          _selectedCategory == 'All' || item.category == _selectedCategory;
      final matchesVeg = !_vegOnly || item.isVeg;
      return matchesCat && matchesVeg;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.restaurant;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Colors.white,
                  elevation: 0.5,
                  foregroundColor: AppColors.textDark,
                  title: Text(
                    r.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(
                        r.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color:
                            r.isFavorite ? AppColors.error : AppColors.textDark,
                      ),
                      onPressed: () =>
                          setState(() => r.isFavorite = !r.isFavorite),
                    ),
                  ],
                ),

                // Restaurant Details Card
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.grey.shade200),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.name,
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF267E3E),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Text('${r.rating}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.star_rounded,
                                      size: 14, color: Colors.white),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(r.cuisines,
                            style: const TextStyle(
                                fontSize: 12.5, color: AppColors.textMuted)),
                        const SizedBox(height: 4),
                        Text('${r.area} • ${r.distanceKm} km away',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted)),
                        const Divider(height: 20),
                        Row(
                          children: [
                            const Icon(Icons.delivery_dining_rounded,
                                size: 20, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text('${r.deliveryTimeMinutes} mins',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 13)),
                            const SizedBox(width: 14),
                            const Icon(Icons.currency_rupee_rounded,
                                size: 16, color: AppColors.textMuted),
                            Text(
                                '₹${r.avgCostForTwo.toStringAsFixed(0)} for two',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted)),
                          ],
                        ),
                        if (r.hasOffer) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF3E6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.discount_rounded,
                                    color: AppColors.primary, size: 15),
                                const SizedBox(width: 6),
                                Text(
                                  r.offerText,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                // Category & Veg Filter Chips
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 42,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      children: [
                        // Veg only toggle chip
                        FilterChip(
                          avatar: Icon(Icons.circle,
                              size: 10,
                              color: _vegOnly
                                  ? const Color(0xFF2FAE60)
                                  : Colors.grey),
                          label: const Text('Veg Only',
                              style: TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                          selected: _vegOnly,
                          selectedColor:
                              const Color(0xFF2FAE60).withValues(alpha: 0.15),
                          backgroundColor: AppColors.inputFill,
                          onSelected: (val) => setState(() => _vegOnly = val),
                        ),
                        const SizedBox(width: 8),
                        ..._categories.map((cat) {
                          final isSelected = _selectedCategory == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                cat,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textDark,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: AppColors.primary,
                              backgroundColor: AppColors.inputFill,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),

                // Menu Items List (Zomato/Swiggy Card Style with ADD counters)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 85),
                  sliver: SliverList.builder(
                    itemCount: _filteredMenu.length,
                    itemBuilder: (context, i) {
                      final item = _filteredMenu[i];
                      return ListenableBuilder(
                        listenable: CartService.instance,
                        builder: (context, _) {
                          final quantity =
                              CartService.instance.getItemQuantity(item.id);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            item.isVeg
                                                ? Icons.crop_square_rounded
                                                : Icons.change_history_rounded,
                                            size: 15,
                                            color: item.isVeg
                                                ? const Color(0xFF2FAE60)
                                                : AppColors.error,
                                          ),
                                          if (item.isBestseller) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFFFF3E6),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: const Text('BESTSELLER',
                                                  style: TextStyle(
                                                      color: AppColors.primary,
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w800)),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(item.name,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14)),
                                      const SizedBox(height: 4),
                                      Text('₹${item.price.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5)),
                                      if (item.description.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          item.description,
                                          style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11.5,
                                              height: 1.3),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // ADD button or quantity adjuster
                                Column(
                                  children: [
                                    if (item.imageUrl.isNotEmpty) ...[
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          item.imageUrl,
                                          width: 90,
                                          height: 90,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const SizedBox.shrink(),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    Container(
                                      width: 90,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.5)),
                                        boxShadow: [
                                          BoxShadow(
                                              color: Colors.black
                                                  .withValues(alpha: 0.05),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2)),
                                        ],
                                      ),
                                      child: quantity == 0
                                          ? InkWell(
                                              onTap: () {
                                                final ok = CartService.instance
                                                    .addItem(widget.restaurant,
                                                        item);
                                                if (!ok) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                        content: Text(
                                                            'Your cart contains items from another restaurant. Clear cart first!')),
                                                  );
                                                }
                                              },
                                              child: const Center(
                                                child: Text('ADD',
                                                    style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            AppColors.primary,
                                                        fontSize: 13)),
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceEvenly,
                                              children: [
                                                InkWell(
                                                  onTap: () => CartService
                                                      .instance
                                                      .removeItem(item),
                                                  child: const Icon(
                                                      Icons.remove,
                                                      size: 16,
                                                      color: AppColors.primary),
                                                ),
                                                Text('$quantity',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        fontSize: 13,
                                                        color:
                                                            AppColors.primary)),
                                                InkWell(
                                                  onTap: () => CartService
                                                      .instance
                                                      .addItem(
                                                          widget.restaurant,
                                                          item),
                                                  child: const Icon(Icons.add,
                                                      size: 16,
                                                      color: AppColors.primary),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),

            // Persistent Floating Cart Pill (Swiggy style)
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
                        color: const Color(0xFF267E3E),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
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
